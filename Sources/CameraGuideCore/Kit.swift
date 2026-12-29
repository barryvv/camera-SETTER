import Foundation

/// A lens the photographer actually owns. Zooms store both ends; the setup uses the slower maximum aperture at the chosen focal length.
public struct SavedLens: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var focalMin: Double
    public var focalMax: Double
    public var apertureWide: Double
    public var apertureTele: Double

    public init(
        id: String = UUID().uuidString,
        name: String,
        focalMin: Double,
        focalMax: Double,
        apertureWide: Double,
        apertureTele: Double
    ) {
        self.id = id
        self.name = name
        self.focalMin = min(focalMin, focalMax)
        self.focalMax = max(focalMin, focalMax)
        self.apertureWide = apertureWide
        self.apertureTele = apertureTele
    }

    public func maxAperture(at focal: Double) -> Double {
        let clamped = min(max(focal, focalMin), focalMax)
        if focalMax - focalMin < 0.5 { return max(apertureWide, apertureTele) }
        let t = (clamped - focalMin) / (focalMax - focalMin)
        let wide = log2(max(apertureWide, 0.7))
        let tele = log2(max(apertureTele, 0.7))
        return pow(2, wide + (tele - wide) * t)
    }
}

public enum FlashPlacement: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case onCamera
    case offCamera

    public var id: String { rawValue }
}

public struct FlashSetup: Codable, Equatable, Hashable, Sendable {
    public var enabled: Bool
    public var placement: FlashPlacement
    /// Guide number in meters at ISO 100.
    public var guideNumber: Double
    public var distanceMeters: Double
    /// Light lost to bounce, a softbox, or an umbrella.
    public var modifierStops: Double

    public init(
        enabled: Bool = false,
        placement: FlashPlacement = .onCamera,
        guideNumber: Double = 40,
        distanceMeters: Double = 3,
        modifierStops: Double = 0
    ) {
        self.enabled = enabled
        self.placement = placement
        self.guideNumber = guideNumber
        self.distanceMeters = distanceMeters
        self.modifierStops = modifierStops
    }
}

public struct FlashAdvice: Equatable, Sendable {
    public var fullPowerAperture: Double
    public var matchPowerStops: Double
    public var fillPowerStops: Double
    public var fillCompensation: Double
    public var needsHighSpeedSync: Bool
    public var summary: String

    public init(
        fullPowerAperture: Double,
        matchPowerStops: Double,
        fillPowerStops: Double,
        fillCompensation: Double,
        needsHighSpeedSync: Bool,
        summary: String
    ) {
        self.fullPowerAperture = fullPowerAperture
        self.matchPowerStops = matchPowerStops
        self.fillPowerStops = fillPowerStops
        self.fillCompensation = fillCompensation
        self.needsHighSpeedSync = needsHighSpeedSync
        self.summary = summary
    }
}

public struct BracketPlan: Equatable, Sendable {
    public var frames: Int
    public var step: Double
    public var dial: String
    public var values: [String]
    public var reason: String

    public init(frames: Int, step: Double, dial: String, values: [String], reason: String) {
        self.frames = frames
        self.step = step
        self.dial = dial
        self.values = values
        self.reason = reason
    }
}

public struct FavoriteShot: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var savedAt: Date
    public var request: ShootingRequest

    public init(id: String = UUID().uuidString, name: String, savedAt: Date = Date(), request: ShootingRequest) {
        self.id = id
        self.name = name
        self.savedAt = savedAt
        self.request = request
    }
}

extension ShootingRequest {
    public mutating func apply(lens: SavedLens) {
        lensID = lens.id
        focalLength = min(max(focalLength, lens.focalMin), lens.focalMax)
        maxAperture = lens.maxAperture(at: focalLength)
    }
}

public enum KitMath {
    /// Raise ISO to the body's base when the ISO-100 solve sits below it, then take the extra light back with shutter or aperture.
    public static func applyBaseISO(
        aperture: Double,
        shutter: Double,
        iso: Double,
        baseISO: Double,
        lensMax: Double,
        maxShutter: Double,
        targetEV: Double
    ) -> ExposureSetting {
        let base = max(baseISO, 50)
        guard iso + 0.5 < base else {
            return ExposureSetting(aperture: aperture, shutter: shutter, iso: max(iso, base))
        }
        let extra = log2(base / max(iso, 1))
        let faster = shutter / pow(2, extra)
        let limit = max(maxShutter, ExposureGrid.fastestShutter)
        if faster + 1e-9 >= limit {
            let snapped = ExposureGrid.snapShutterNearest(faster)
            let nextISO = ExposureGrid.snapISO(
                ExposureMath.iso(aperture: aperture, shutter: snapped, targetEV: targetEV),
                min: base,
                max: 51200
            )
            return ExposureSetting(aperture: aperture, shutter: snapped, iso: nextISO)
        }
        let limited = ExposureGrid.snapShutterNearest(limit)
        let needed = ExposureMath.aperture(shutter: limited, iso: base, targetEV: targetEV)
        let nextAperture = needed > aperture + 0.05
            ? ExposureGrid.snapAperture(min(max(needed, lensMax), 22), notFasterThan: lensMax)
            : aperture
        let nextISO = ExposureGrid.snapISO(
            ExposureMath.iso(aperture: nextAperture, shutter: limited, targetEV: targetEV),
            min: base,
            max: 51200
        )
        return ExposureSetting(aperture: nextAperture, shutter: limited, iso: nextISO)
    }

    /// If the body cannot reach the recommended shutter, slow to its limit and take the light back with ISO, then aperture.
    public static func respectMaxShutter(
        aperture: Double,
        shutter: Double,
        iso: Double,
        maxShutter: Double,
        lensMax: Double,
        baseISO: Double,
        targetEV: Double
    ) -> ExposureSetting {
        guard shutter + 1e-9 < maxShutter else {
            return ExposureSetting(aperture: aperture, shutter: shutter, iso: iso)
        }
        let limited = ExposureGrid.snapShutterNearest(maxShutter)
        var nextISO = ExposureMath.iso(aperture: aperture, shutter: limited, targetEV: targetEV)
        var nextAperture = aperture
        if nextISO < baseISO {
            nextISO = baseISO
            let needed = ExposureMath.aperture(shutter: limited, iso: baseISO, targetEV: targetEV)
            nextAperture = ExposureGrid.snapAperture(min(max(needed, lensMax), 22), notFasterThan: lensMax)
            nextISO = ExposureGrid.snapISO(
                ExposureMath.iso(aperture: nextAperture, shutter: limited, targetEV: targetEV),
                min: baseISO,
                max: 51200
            )
        } else {
            nextISO = ExposureGrid.snapISO(nextISO, min: baseISO, max: 51200)
        }
        return ExposureSetting(aperture: nextAperture, shutter: limited, iso: nextISO)
    }

    public static func flashAdvice(
        setup: FlashSetup,
        aperture: Double,
        shutter: Double,
        iso: Double,
        syncSpeed: Double,
        language: Language
    ) -> FlashAdvice? {
        guard setup.enabled else { return nil }
        let distance = max(setup.distanceMeters, 0.3)
        let gn = max(setup.guideNumber, 1) * sqrt(max(iso, 1) / 100) / pow(2, max(setup.modifierStops, 0) / 2)
        let full = gn / distance
        let match = 2 * log2(max(full, 0.1) / max(aperture, 0.1))
        let fill = match + 1
        let hss = shutter + 1e-9 < syncSpeed
        let place = setup.placement == .offCamera
        let summary: String
        if language == .en {
            let sync = hss
                ? "The recommended shutter is faster than the sync speed, so the flash needs high-speed sync or the shutter has to drop to \(ExposureFormat.shutter(syncSpeed))."
                : "The shutter is at or slower than the sync speed, so a normal flash exposure works."
            if match < -0.3 {
                summary = "At \(ExposureFormat.aperture(aperture)) and \(Int(distance.rounded())) m, even full power is about \(ExposureFormat.stops(-match)) stops short. Move closer, raise ISO, or open the aperture. \(sync)"
            } else {
                summary = "Full power would suit about \(ExposureFormat.aperture(full)). To match the ambient aperture, set the flash about \(ExposureFormat.stops(match)) stops down. For fill, go one stop further, about \(ExposureFormat.stops(fill)) stops down, or set flash compensation to −1. \(place ? "Distance is from the flash head to the subject." : "Distance is from the camera to the subject.") \(sync)"
            }
        } else if match < -0.3 {
            let sync = hss
                ? "推荐快门快过同步速度，需要高速同步，或者把快门降到 \(ExposureFormat.shutter(syncSpeed))。"
                : "快门不快过同步速度，普通闪光可以同步。"
            summary = "在 \(ExposureFormat.aperture(aperture))、\(ExposureFormat.stops(distance)) 米时，全功率仍大约欠 \(ExposureFormat.stops(-match)) 档。靠近一点、提高 ISO，或开大光圈。\(sync)"
        } else {
            let sync = hss
                ? "推荐快门快过同步速度，需要高速同步，或者把快门降到 \(ExposureFormat.shutter(syncSpeed))。"
                : "快门不快过同步速度，普通闪光可以同步。"
            let whereText = place ? "距离按灯头到主体算。" : "距离按相机到主体算。"
            summary = "全功率大约适合 \(ExposureFormat.aperture(full))。要和现场光圈一致，闪光大约减 \(ExposureFormat.stops(match)) 档。做补光再减 1 档，大约减 \(ExposureFormat.stops(fill)) 档，或把闪光补偿设为 −1。\(whereText)\(sync)"
        }
        return FlashAdvice(
            fullPowerAperture: full,
            matchPowerStops: match,
            fillPowerStops: fill,
            fillCompensation: -1,
            needsHighSpeedSync: hss,
            summary: summary
        )
    }

    public static func bracket(
        sceneID: String,
        backlight: Bool,
        weather: Weather,
        mode: ShootingMode,
        usesAutoISO: Bool,
        exposure: ExposureSetting,
        language: Language
    ) -> BracketPlan? {
        let wide = ["landscape", "architecture", "night", "wedding"].contains(sceneID) || backlight || weather == .snow
        guard wide else { return nil }
        let step = (backlight || weather == .snow) ? 1.0 : 2.0 / 3.0
        let meterDrives = usesAutoISO || mode == .aperture || mode == .shutter || mode == .program
        let dial = meterDrives
            ? (language == .en ? "exposure compensation" : "曝光补偿")
            : (language == .en ? "shutter" : "快门")
        let offsets = [-step, 0, step]
        let values: [String] = offsets.map { offset in
            if meterDrives {
                return ExposureFormat.signedStops(offset)
            }
            let shutter = ExposureGrid.snapShutterNearest(exposure.shutter / pow(2, offset))
            return ExposureFormat.shutter(shutter)
        }
        let reason: String
        if language == .en {
            reason = meterDrives
                ? "This scene has a wide brightness range. Shoot three frames, \(ExposureFormat.stops(step)) stops apart, by changing exposure compensation. Keep aperture and the ISO ceiling fixed."
                : "This scene has a wide brightness range. Shoot three frames, \(ExposureFormat.stops(step)) stops apart, by changing the shutter. Keep aperture and ISO fixed."
        } else {
            reason = meterDrives
                ? "这个场景明暗跨度大。用曝光补偿拍三张，间隔 \(ExposureFormat.stops(step)) 档。光圈和自动 ISO 上限不要跟着改。"
                : "这个场景明暗跨度大。用快门拍三张，间隔 \(ExposureFormat.stops(step)) 档。光圈和 ISO 保持不变。"
        }
        return BracketPlan(frames: 3, step: step, dial: dial, values: values, reason: reason)
    }

    /// A sketch of the recommended exposure, not a histogram read from the camera.
    public static func histogram(
        backlight: Bool,
        weather: Weather,
        light: LightCondition,
        exposureError: Double
    ) -> [Double] {
        let bins = 24
        var values = [Double](repeating: 0, count: bins)
        let center = 11.0 + exposureError * 2
        let highlight = (backlight || weather == .snow) ? 4.5 : 0
        for index in 0..<bins {
            let x = Double(index)
            let subject = exp(-pow(x - center, 2) / 18)
            let bright = highlight > 0 ? exp(-pow(x - (20 + highlight * 0.2), 2) / 8) * 0.85 : 0
            let night = (light == .night || light == .darkSky || light == .indoorDim) ? exp(-pow(x - 4, 2) / 10) * 0.7 : 0
            values[index] = subject + bright + night
        }
        let peak = values.max() ?? 1
        return values.map { $0 / max(peak, 0.001) }
    }
}
