import Foundation

/// Exposure is the ISO-100 exposure value of a camera setting:
/// `EV = log2(N² / t) − log2(ISO / 100)`.
/// A higher EV is a darker picture for the same scene. Sunny 16 (f/16, 1/125, ISO 100) is about EV 15.
public enum ExposureMath {
    public static func ev100(aperture: Double, shutter: Double) -> Double {
        log2((aperture * aperture) / shutter)
    }

    /// Scene EV that these settings would expose as middle gray.
    public static func meteredEV(aperture: Double, shutter: Double, iso: Double) -> Double {
        ev100(aperture: aperture, shutter: shutter) - log2(iso / 100)
    }

    public static func meteredEV(_ setting: ExposureSetting) -> Double {
        meteredEV(aperture: setting.aperture, shutter: setting.shutter, iso: setting.iso)
    }

    /// ISO that places `targetEV` on middle gray at this aperture and shutter.
    public static func iso(aperture: Double, shutter: Double, targetEV: Double) -> Double {
        let n2 = aperture * aperture
        return 100 * (n2 / shutter) / pow(2, targetEV)
    }

    public static func shutter(aperture: Double, iso: Double, targetEV: Double) -> Double {
        let n2 = aperture * aperture
        return n2 * 100 / (pow(2, targetEV) * iso)
    }

    public static func aperture(shutter: Double, iso: Double, targetEV: Double) -> Double {
        let n2 = shutter * pow(2, targetEV) * iso / 100
        return sqrt(max(n2, 0.01))
    }

    /// Positive when `current` is brighter than `baseline`.
    public static func brightnessDelta(baseline: ExposureSetting, current: ExposureSetting) -> Double {
        meteredEV(baseline) - meteredEV(current)
    }

    public static func stopsBetween(_ lhs: Double, _ rhs: Double) -> Double {
        log2(rhs / lhs)
    }

    /// Reciprocal rule with crop and a conservative stabilization credit.
    /// `1 / (focalLength × crop / 2^stops)`.
    public static func handholdShutter(focalLength: Double, crop: Double, stabilizationStops: Double) -> Double {
        let denominator = max(focalLength * crop / pow(2, stabilizationStops), 1)
        return 1 / denominator
    }

    /// 400 rule: simpler than NPF, stricter than the 500 rule on high-resolution sensors.
    public static func starShutterLimit(focalLength: Double, crop: Double) -> Double {
        400 / max(focalLength * crop, 1)
    }
}

public enum ExposureGrid {
    public static let apertures: [Double] = [
        1, 1.1, 1.2, 1.4, 1.6, 1.8, 2, 2.2, 2.5, 2.8, 3.2, 3.5, 4, 4.5, 5, 5.6, 6.3, 7.1, 8, 9, 10, 11,
        13, 14, 16, 18, 20, 22,
    ]

    /// Slowest first.
    public static let shutterDurations: [Double] = {
        let raw: [Double] = [
            30, 25, 20, 15, 13, 10, 8, 6, 5, 4, 3.2, 2.5, 2, 1.6, 1.3, 1,
            0.8, 0.6, 0.5, 0.4, 0.3, 1.0 / 4, 1.0 / 5, 1.0 / 6, 1.0 / 8, 1.0 / 10, 1.0 / 13,
            1.0 / 15, 1.0 / 20, 1.0 / 25, 1.0 / 30, 1.0 / 40, 1.0 / 50, 1.0 / 60, 1.0 / 80,
            1.0 / 100, 1.0 / 125, 1.0 / 160, 1.0 / 200, 1.0 / 250, 1.0 / 320, 1.0 / 400,
            1.0 / 500, 1.0 / 640, 1.0 / 800, 1.0 / 1000, 1.0 / 1250, 1.0 / 1600, 1.0 / 2000,
            1.0 / 2500, 1.0 / 3200, 1.0 / 4000, 1.0 / 5000, 1.0 / 6400, 1.0 / 8000,
        ]
        return raw.sorted(by: >)
    }()

    public static let isoValues: [Double] = [
        50, 64, 80, 100, 125, 160, 200, 250, 320, 400, 500, 640, 800,
        1000, 1250, 1600, 2000, 2500, 3200, 4000, 5000, 6400, 8000,
        10000, 12800, 16000, 20000, 25600, 32000, 40000, 51200,
    ]

    public static let fastestShutter = 1.0 / 8000
    public static let slowestShutter = 30.0
    public static let baseISO = 100.0
    /// Action scenes stop spending extra light on shutter speed once they reach this.
    public static let actionShutterCap = 1.0 / 4000

    public static func nearest(_ value: Double, in grid: [Double]) -> Double {
        grid.min { lhs, rhs in
            let left = abs(log2(lhs / value))
            let right = abs(log2(rhs / value))
            if abs(left - right) < 1e-9 { return lhs < rhs }
            return left < right
        } ?? value
    }

    public static func snapAperture(_ desired: Double, notFasterThan lensMax: Double) -> Double {
        let allowed = apertures.filter { $0 + 1e-6 >= lensMax && $0 <= 22 }
        let pool = allowed.isEmpty ? apertures : allowed
        return nearest(max(desired, lensMax), in: pool)
    }

    /// Slowest standard shutter that is still at least as fast as `limit` (duration ≤ limit).
    public static func snapShutter(notSlowerThan limit: Double) -> Double {
        let capped = min(max(limit, fastestShutter), slowestShutter)
        let candidates = shutterDurations.filter { $0 <= capped + 1e-9 }
        return candidates.max() ?? fastestShutter
    }

    public static func snapShutterNearest(_ value: Double) -> Double {
        let capped = min(max(value, fastestShutter), slowestShutter)
        return nearest(capped, in: shutterDurations)
    }

    /// Nearest standard shutter to `ideal`, without going slower than `floor` when one is set.
    public static func snapShutter(_ ideal: Double, notSlowerThan floor: Double?) -> Double {
        var chosen = snapShutterNearest(ideal)
        if let floor {
            let limit = min(floor, ideal)
            if chosen > limit + 1e-9 {
                chosen = snapShutter(notSlowerThan: limit)
            }
        }
        return max(chosen, fastestShutter)
    }

    public static func snapISO(_ value: Double, min minISO: Double = 100, max maxISO: Double = 51200) -> Double {
        let clamped = min(max(value, minISO), maxISO)
        let pool = isoValues.filter { $0 + 1e-6 >= minISO && $0 <= maxISO + 1e-6 }
        return nearest(clamped, in: pool.isEmpty ? isoValues : pool)
    }

    public static func nextAperture(after current: Double, wider: Bool, lensMax: Double) -> Double {
        let allowed = apertures.filter { $0 + 1e-6 >= lensMax }
        guard let index = allowed.enumerated().min(by: { abs(log2($0.element / current)) < abs(log2($1.element / current)) })?.offset else {
            return current
        }
        let next = wider ? index - 1 : index + 1
        if allowed.indices.contains(next) { return allowed[next] }
        return allowed[index]
    }

    public static func nextShutter(after current: Double, faster: Bool) -> Double {
        let grid = shutterDurations
        guard let index = grid.enumerated().min(by: { abs(log2($0.element / current)) < abs(log2($1.element / current)) })?.offset else {
            return current
        }
        // Durations are sorted slowest first, so a faster shutter is the next index.
        let next = faster ? index + 1 : index - 1
        if grid.indices.contains(next) { return grid[next] }
        return grid[index]
    }

    public static func nextISO(after current: Double, higher: Bool) -> Double {
        let grid = isoValues
        guard let index = grid.enumerated().min(by: { abs(log2($0.element / current)) < abs(log2($1.element / current)) })?.offset else {
            return current
        }
        let next = higher ? index + 1 : index - 1
        if grid.indices.contains(next) { return grid[next] }
        return grid[index]
    }
}

public enum ExposureFormat {
    public static func aperture(_ value: Double) -> String {
        let snapped = ExposureGrid.nearest(value, in: ExposureGrid.apertures)
        if abs(log2(snapped / value)) < 0.08 {
            return "f/" + trim(snapped)
        }
        return "f/" + trim(value)
    }

    public static func shutter(_ value: Double) -> String {
        let snapped = ExposureGrid.nearest(value, in: ExposureGrid.shutterDurations)
        let display = abs(log2(snapped / value)) < 0.08 ? snapped : value
        if display >= 0.3 - 1e-6 {
            if display >= 10 || abs(display - display.rounded()) < 0.05 {
                return "\(Int(display.rounded()))″"
            }
            return String(format: "%.1f″", display)
        }
        let denominator = max(Int((1.0 / display).rounded()), 1)
        return "1/\(denominator)"
    }

    public static func iso(_ value: Double) -> String {
        let snapped = ExposureGrid.nearest(value, in: ExposureGrid.isoValues)
        let display = abs(log2(snapped / max(value, 1))) < 0.08 ? snapped : value
        return "ISO \(Int(display.rounded()))"
    }

    public static func stops(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if abs(rounded - rounded.rounded()) < 0.001 {
            return String(format: "%.0f", rounded)
        }
        return String(format: "%.1f", rounded)
    }

    public static func signedStops(_ value: Double) -> String {
        if abs(value) < 0.05 { return "0" }
        let body = stops(abs(value))
        return value > 0 ? "+\(body)" : "−\(body)"
    }

    public static func ev(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    public static func millimeters(_ value: Double) -> String {
        if abs(value - value.rounded()) < 0.05 {
            return String(Int(value.rounded()))
        }
        return String(format: "%.1f", value)
    }

    public static func crop(_ value: Double) -> String {
        if abs(value - value.rounded()) < 0.05 {
            return String(Int(value.rounded()))
        }
        return String(format: "%.1f", value)
    }

    private static func trim(_ value: Double) -> String {
        if abs(value - value.rounded()) < 0.05 {
            return String(Int(value.rounded()))
        }
        let text = String(format: "%.1f", value)
        return text
    }
}

public enum ExposureAdjuster {
    /// Change one dial. When `keepExposureEqual` is set, solve another dial so the
    /// picture stays as bright as `baseline`, then report whatever stop is left over
    /// after the value is forced onto a real camera setting.
    public static func apply(
        baseline: ExposureSetting,
        current: ExposureSetting,
        change: ExposureParameter,
        to rawValue: Double,
        keepExposureEqual: Bool,
        compensateUsing preference: ExposureParameter,
        context: ExposureContext,
        language: Language
    ) -> ExposureTradeoff {
        var setting = current
        let snapped = snap(change, rawValue, context: context)
        switch change {
        case .aperture: setting.aperture = snapped
        case .shutter: setting.shutter = snapped
        case .iso: setting.iso = snapped
        }

        var compensated: ExposureParameter?
        if keepExposureEqual {
            let partner = partner(for: change, preference: preference)
            compensated = partner
            let target = ExposureMath.meteredEV(baseline)
            switch partner {
            case .aperture:
                let solved = ExposureMath.aperture(shutter: setting.shutter, iso: setting.iso, targetEV: target)
                setting.aperture = snap(.aperture, solved, context: context)
            case .shutter:
                let solved = ExposureMath.shutter(aperture: setting.aperture, iso: setting.iso, targetEV: target)
                setting.shutter = snap(.shutter, solved, context: context)
            case .iso:
                let solved = ExposureMath.iso(aperture: setting.aperture, shutter: setting.shutter, targetEV: target)
                setting.iso = snap(.iso, solved, context: context)
            }
        }

        return analyze(
            baseline: baseline,
            current: setting,
            compensatedWith: compensated,
            context: context,
            language: language
        )
    }

    public static func analyze(
        baseline: ExposureSetting,
        current: ExposureSetting,
        compensatedWith: ExposureParameter? = nil,
        context: ExposureContext,
        language: Language
    ) -> ExposureTradeoff {
        let delta = ExposureMath.brightnessDelta(baseline: baseline, current: current)
        return ExposureTradeoff(
            setting: current,
            brightnessDeltaStops: delta,
            compensatedWith: compensatedWith,
            warnings: warnings(current: current, delta: delta, context: context, language: language)
        )
    }

    public static func warnings(
        current: ExposureSetting,
        delta: Double,
        context: ExposureContext,
        language: Language
    ) -> [PhotoWarning] {
        var notes: [PhotoWarning] = []
        if current.aperture + 0.05 < context.lensMaxAperture {
            notes.append(
                PhotoWarning(
                    id: "beyondLens",
                    severity: .serious,
                    message: Loc(
                        zh: "f/\(ExposureFormat.trimPublic(current.aperture)) 比这支镜头的最大光圈 f/\(ExposureFormat.trimPublic(context.lensMaxAperture)) 还大，机身做不到。",
                        en: "f/\(ExposureFormat.trimPublic(current.aperture)) is faster than this lens (f/\(ExposureFormat.trimPublic(context.lensMaxAperture)))."
                    ).resolve(language)
                )
            )
        }
        if let motion = context.motionLongest, slower(current.shutter, than: motion, by: 0.33) {
            let stops = ExposureFormat.stops(log2(current.shutter / motion))
            notes.append(
                PhotoWarning(
                    id: "motionBlur",
                    severity: .serious,
                    message: Loc(
                        zh: "快门比主体所需的 \(ExposureFormat.shutter(motion)) 慢了约 \(stops) 档，运动主体容易糊。",
                        en: "Shutter is about \(stops) stops slower than the \(ExposureFormat.shutter(motion)) this subject needs, so motion blur is likely."
                    ).resolve(language)
                )
            )
        }
        if let stability = context.stabilityLongest, slower(current.shutter, than: stability, by: 0.33) {
            let stops = ExposureFormat.stops(log2(current.shutter / stability))
            let message: Loc
            if context.handheld {
                message = Loc(
                    zh: "快门比手持安全快门 \(ExposureFormat.shutter(stability)) 慢了约 \(stops) 档，画面容易抖。",
                    en: "Shutter is about \(stops) stops slower than the handheld limit \(ExposureFormat.shutter(stability)). Camera shake is likely."
                )
            } else {
                message = Loc(
                    zh: "这支焦距即使上了脚架，也不宜慢于 \(ExposureFormat.shutter(stability))（快门震动或大气抖动）。现在慢了约 \(stops) 档。",
                    en: "Even on a tripod this focal length wants \(ExposureFormat.shutter(stability)) or faster. You are about \(stops) stops slower."
                )
            }
            notes.append(PhotoWarning(id: "cameraShake", severity: .serious, message: message.resolve(language)))
        }
        if let stars = context.starLongest, slower(current.shutter, than: stars, by: 0.25) {
            notes.append(
                PhotoWarning(
                    id: "starTrails",
                    severity: .caution,
                    message: Loc(
                        zh: "快门长于 400 法则的 \(ExposureFormat.shutter(stars))，星星会拉成短线。",
                        en: "Shutter is longer than the 400-rule limit of \(ExposureFormat.shutter(stars)), so stars will trail."
                    ).resolve(language)
                )
            )
        }
        if current.iso > context.noisyISO + 1 {
            notes.append(
                PhotoWarning(
                    id: "noise",
                    severity: .serious,
                    message: Loc(
                        zh: "ISO \(Int(current.iso.rounded())) 已经高于这块传感器比较稳妥的 \(Int(context.noisyISO.rounded()))，暗部噪点和彩噪会很明显。",
                        en: "ISO \(Int(current.iso.rounded())) is above a practical \(Int(context.noisyISO.rounded())) for this sensor. Noise and color blotches will show."
                    ).resolve(language)
                )
            )
        } else if current.iso > context.cleanISO + 1 {
            notes.append(
                PhotoWarning(
                    id: "noise",
                    severity: .caution,
                    message: Loc(
                        zh: "ISO \(Int(current.iso.rounded())) 高于干净范围（约 \(Int(context.cleanISO.rounded()))）。可以接受，但不宜再大幅裁切。",
                        en: "ISO \(Int(current.iso.rounded())) is above the clean range (about \(Int(context.cleanISO.rounded()))). Fine unless you crop hard."
                    ).resolve(language)
                )
            )
        }
        if context.wantsDeepDOF {
            let widerStops = 2 * log2(context.creativeAperture / current.aperture)
            if widerStops > 1 {
                notes.append(
                    PhotoWarning(
                        id: "shallowDOF",
                        severity: .caution,
                        message: Loc(
                            zh: "光圈比这个场景要的 \(ExposureFormat.aperture(context.creativeAperture)) 大约 \(ExposureFormat.stops(widerStops)) 档，景深会明显变浅，前后景可能对不齐。",
                            en: "Aperture is about \(ExposureFormat.stops(widerStops)) stops wider than the \(ExposureFormat.aperture(context.creativeAperture)) this scene wants. Depth of field will be shallow."
                        ).resolve(language)
                    )
                )
            }
        }
        if current.aperture > context.diffractionAperture + 0.4 {
            notes.append(
                PhotoWarning(
                    id: "diffraction",
                    severity: .caution,
                    message: Loc(
                        zh: "\(ExposureFormat.aperture(current.aperture)) 已经过了这块传感器的衍射起点（约 \(ExposureFormat.aperture(context.diffractionAperture))），全开像素会变糊。",
                        en: "\(ExposureFormat.aperture(current.aperture)) is past diffraction for this sensor (around \(ExposureFormat.aperture(context.diffractionAperture))). Fine detail softens."
                    ).resolve(language)
                )
            )
        }
        if current.shutter < context.fastestShutter * 0.95 {
            notes.append(
                PhotoWarning(
                    id: "shutterCeiling",
                    severity: .caution,
                    message: Loc(
                        zh: "快门快于 1/8000，多数无反的机械快门和电子快门都到不了。请收光圈或加 ND。",
                        en: "Faster than 1/8000, which most mirrorless bodies cannot do. Stop down or add an ND filter."
                    ).resolve(language)
                )
            )
        }
        if delta > 0.6 {
            let extra = context.highlightSensitive
                ? Loc(zh: "高光场景还会裁掉白雪或婚纱的层次。", en: "Bright subjects such as snow or a white dress will clip.")
                : Loc(zh: "", en: "")
            notes.append(
                PhotoWarning(
                    id: "overexposed",
                    severity: .caution,
                    message: Loc(
                        zh: "比推荐曝光亮了 \(ExposureFormat.stops(delta)) 档。\(extra.zh)",
                        en: "\(ExposureFormat.stops(delta)) stops brighter than the recommendation. \(extra.en)"
                    ).resolve(language)
                )
            )
        } else if delta < -0.6 {
            notes.append(
                PhotoWarning(
                    id: "underexposed",
                    severity: .caution,
                    message: Loc(
                        zh: "比推荐曝光暗了 \(ExposureFormat.stops(-delta)) 档，暗部噪点会更重，后期提亮也不如当时多给曝光。",
                        en: "\(ExposureFormat.stops(-delta)) stops darker than the recommendation. Shadows will be noisy if you lift them later."
                    ).resolve(language)
                )
            )
        }
        return notes
    }

    private static func slower(_ shutter: Double, than limit: Double, by stops: Double) -> Bool {
        log2(shutter / limit) > stops
    }

    private static func partner(for change: ExposureParameter, preference: ExposureParameter) -> ExposureParameter {
        if preference != change { return preference }
        switch change {
        case .aperture: return .shutter
        case .shutter: return .iso
        case .iso: return .shutter
        }
    }

    private static func snap(_ parameter: ExposureParameter, _ value: Double, context: ExposureContext) -> Double {
        switch parameter {
        case .aperture:
            return ExposureGrid.snapAperture(value, notFasterThan: context.lensMaxAperture)
        case .shutter:
            return ExposureGrid.snapShutterNearest(min(max(value, context.fastestShutter), context.slowestShutter))
        case .iso:
            return ExposureGrid.snapISO(value, min: context.minISO, max: context.maxISO)
        }
    }
}

extension ExposureFormat {
    static func trimPublic(_ value: Double) -> String {
        if abs(value - value.rounded()) < 0.05 {
            return String(Int(value.rounded()))
        }
        return String(format: "%.1f", value)
    }
}
