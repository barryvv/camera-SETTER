import Foundation

// MARK: - Conditions

public enum LightCondition: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case harshNoon
    case brightDay
    case goldenHour
    case overcast
    case blueHour
    case night
    case darkSky
    case indoorBright
    case indoorDim

    public var id: String { rawValue }

    /// Incident-light EV at ISO 100 for a typical scene in this light, before weather.
    /// Sunny 16 is EV 15. Dark-sky is the Milky Way core, about EV −7.5.
    public var baseEV: Double {
        switch self {
        case .harshNoon: return 15
        case .brightDay: return 14
        case .goldenHour: return 12
        case .overcast: return 12
        case .blueHour: return 7
        case .night: return 4.5
        case .darkSky: return -7.5
        case .indoorBright: return 8
        case .indoorDim: return 5
        }
    }

    public var isStrongDaylight: Bool {
        self == .harshNoon || self == .brightDay
    }

    public var isDaylight: Bool {
        switch self {
        case .harshNoon, .brightDay, .goldenHour, .overcast:
            return true
        default:
            return false
        }
    }
}

public enum Weather: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case clear
    case cloudy
    case rain
    case snow
    case fog

    public var id: String { rawValue }
}

public enum SubjectMotion: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case still
    case slow
    case fast

    public var id: String { rawValue }
}

public enum CameraSupport: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case handheld
    case tripod

    public var id: String { rawValue }
}

public enum SensorFormat: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case fullFrame
    case apsc
    case m43

    public var id: String { rawValue }

    /// APS-C uses 1.5 (Nikon/Sony/Fuji). Canon APS-C is about 1.6; treat focal length as slightly longer.
    public var cropFactor: Double {
        switch self {
        case .fullFrame: return 1
        case .apsc: return 1.5
        case .m43: return 2
        }
    }

    /// Landscape aperture with depth of field and diffraction similar to f/8 on full frame.
    public var deepAperture: Double {
        switch self {
        case .fullFrame: return 8
        case .apsc: return 5.6
        case .m43: return 4
        }
    }

    public var diffractionAperture: Double {
        switch self {
        case .fullFrame: return 16
        case .apsc: return 11
        case .m43: return 8
        }
    }

    /// ISO that still looks clean for a large print or a tight crop.
    public var cleanISO: Double {
        switch self {
        case .fullFrame: return 3200
        case .apsc: return 1600
        case .m43: return 800
        }
    }

    /// Acceptable ISO when the alternative is motion blur. Auto ISO ceiling in normal light.
    public var okISO: Double {
        switch self {
        case .fullFrame: return 12800
        case .apsc: return 6400
        case .m43: return 3200
        }
    }

    public var hardISO: Double {
        switch self {
        case .fullFrame: return 25600
        case .apsc: return 12800
        case .m43: return 6400
        }
    }

    /// When action scenes have light to spare, spend it on shutter speed up to this ISO.
    public var actionISOBudget: Double {
        switch self {
        case .fullFrame: return 800
        case .apsc: return 640
        case .m43: return 400
        }
    }
}

public enum Stabilization: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case off
    case optical
    case ibis
    case both

    public var id: String { rawValue }

    /// Stops we are willing to trust. Marketing claims of 7–8 stops are not used for the safety shutter.
    public var conservativeStops: Double {
        switch self {
        case .off: return 0
        case .optical, .ibis: return 3
        case .both: return 4
        }
    }
}

public enum ShootingMode: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case manual
    case aperture
    case shutter
    case program

    public var id: String { rawValue }

    public var letter: String {
        switch self {
        case .manual: return "M"
        case .aperture: return "A"
        case .shutter: return "S"
        case .program: return "P"
        }
    }
}

public enum ExposurePolicy: String, Codable, Sendable {
    case action
    case aperturePriority
    case tripodStill
    case astro
    case fireworks
    case moon
}

public enum WhiteBalancePolicy: String, Codable, Sendable {
    /// Keep the color the eye sees: daylight for sun and blue hour, cloudy for overcast.
    case preserveSceneColor
    case autoMixed
    case daylight
    case tungstenOrAuto
}

public enum FocusMode: String, Codable, Sendable {
    case afS
    case afC
    case manual
}

public enum FocusArea: String, Codable, Sendable {
    case single
    case zone
    case wide
    case center
}

public enum SubjectDetection: String, Codable, Sendable {
    case off
    case humanEye
    case animal
    case animalEye
}

public enum DriveMode: String, Codable, Sendable {
    case single
    case lowBurst
    case highBurst
}

public enum MeteringMode: String, Codable, Sendable {
    case evaluative
    case centerWeighted
    case spot
    case highlightWeighted
    case manual
}

public enum FileFormat: String, Codable, Sendable {
    case raw
    case rawPlusJPEG
}

public enum TimerMode: String, Codable, Sendable {
    case off
    case seconds2
    case seconds5
}

public enum ApertureIntent: Equatable, Sendable {
    case nearWideOpen
    case shallow(Double)
    case moderate(Double)
    case deep
    case fixed(Double)
}

extension ApertureIntent: Codable {
    private enum CodingKeys: String, CodingKey {
        case type
        case f
    }

    public init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let name = try? single.decode(String.self) {
            switch name {
            case "nearWideOpen":
                self = .nearWideOpen
            case "deep":
                self = .deep
            default:
                throw DecodingError.dataCorruptedError(in: single, debugDescription: "Unknown aperture intent \(name)")
            }
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "nearWideOpen":
            self = .nearWideOpen
        case "deep":
            self = .deep
        case "shallow":
            self = .shallow(try container.decode(Double.self, forKey: .f))
        case "moderate":
            self = .moderate(try container.decode(Double.self, forKey: .f))
        case "fixed":
            self = .fixed(try container.decode(Double.self, forKey: .f))
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .type,
                in: container,
                debugDescription: "Unknown aperture intent \(type)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .nearWideOpen:
            var single = encoder.singleValueContainer()
            try single.encode("nearWideOpen")
        case .deep:
            var single = encoder.singleValueContainer()
            try single.encode("deep")
        case .shallow(let f):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode("shallow", forKey: .type)
            try container.encode(f, forKey: .f)
        case .moderate(let f):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode("moderate", forKey: .type)
            try container.encode(f, forKey: .f)
        case .fixed(let f):
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode("fixed", forKey: .type)
            try container.encode(f, forKey: .f)
        }
    }
}

public struct MotionConstraint: Codable, Equatable, Sendable {
    /// Shutter duration in seconds at `referenceFocal` millimeters, full-frame equivalent.
    public var seconds: Double
    public var referenceFocal: Double
    /// Longest exposure still considered sharp (caps wide-angle results).
    public var longest: Double?
    /// Do not demand a faster shutter than this even on very long lenses.
    public var shortest: Double?

    public init(seconds: Double, referenceFocal: Double, longest: Double? = nil, shortest: Double? = nil) {
        self.seconds = seconds
        self.referenceFocal = referenceFocal
        self.longest = longest
        self.shortest = shortest
    }

    /// Required shutter duration. Longer focal length (and crop) shortens it.
    public func duration(focalLength: Double, crop: Double) -> Double {
        let equivalent = max(focalLength * crop, 1)
        var shutter = seconds * referenceFocal / equivalent
        if let longest {
            shutter = min(shutter, longest)
        }
        if let shortest {
            shutter = max(shutter, shortest)
        }
        return shutter
    }
}

public struct MotionRecipe: Codable, Equatable, Sendable {
    public var still: MotionConstraint?
    public var slow: MotionConstraint?
    public var fast: MotionConstraint?

    public init(still: MotionConstraint? = nil, slow: MotionConstraint? = nil, fast: MotionConstraint? = nil) {
        self.still = still
        self.slow = slow
        self.fast = fast
    }

    public func constraint(for motion: SubjectMotion) -> MotionConstraint? {
        switch motion {
        case .still: return still
        case .slow: return slow
        case .fast: return fast
        }
    }
}

public struct SceneProfile: Equatable, Sendable {
    public var policy: ExposurePolicy
    public var aperture: ApertureIntent
    public var motion: MotionRecipe
    public var exposureBias: Double
    public var backlightStops: Double
    public var whiteBalance: WhiteBalancePolicy
    public var focusMode: FocusMode
    public var focusArea: FocusArea
    public var subjectDetection: SubjectDetection
    public var drive: DriveMode
    public var metering: MeteringMode
    public var fileFormat: FileFormat
    public var timer: TimerMode

    public init(
        policy: ExposurePolicy,
        aperture: ApertureIntent,
        motion: MotionRecipe,
        exposureBias: Double = 0,
        backlightStops: Double,
        whiteBalance: WhiteBalancePolicy,
        focusMode: FocusMode,
        focusArea: FocusArea,
        subjectDetection: SubjectDetection,
        drive: DriveMode,
        metering: MeteringMode,
        fileFormat: FileFormat,
        timer: TimerMode
    ) {
        self.policy = policy
        self.aperture = aperture
        self.motion = motion
        self.exposureBias = exposureBias
        self.backlightStops = backlightStops
        self.whiteBalance = whiteBalance
        self.focusMode = focusMode
        self.focusArea = focusArea
        self.subjectDetection = subjectDetection
        self.drive = drive
        self.metering = metering
        self.fileFormat = fileFormat
        self.timer = timer
    }
}

extension SceneProfile: Codable {
    private enum CodingKeys: String, CodingKey {
        case policy, aperture, motion, exposureBias, backlightStops, whiteBalance
        case focusMode, focusArea, subjectDetection, drive, metering, fileFormat, timer
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        policy = try container.decode(ExposurePolicy.self, forKey: .policy)
        aperture = try container.decode(ApertureIntent.self, forKey: .aperture)
        motion = try container.decode(MotionRecipe.self, forKey: .motion)
        exposureBias = try container.decodeIfPresent(Double.self, forKey: .exposureBias) ?? 0
        backlightStops = try container.decode(Double.self, forKey: .backlightStops)
        whiteBalance = try container.decode(WhiteBalancePolicy.self, forKey: .whiteBalance)
        focusMode = try container.decode(FocusMode.self, forKey: .focusMode)
        focusArea = try container.decode(FocusArea.self, forKey: .focusArea)
        subjectDetection = try container.decode(SubjectDetection.self, forKey: .subjectDetection)
        drive = try container.decode(DriveMode.self, forKey: .drive)
        metering = try container.decode(MeteringMode.self, forKey: .metering)
        fileFormat = try container.decode(FileFormat.self, forKey: .fileFormat)
        timer = try container.decode(TimerMode.self, forKey: .timer)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(policy, forKey: .policy)
        try container.encode(aperture, forKey: .aperture)
        try container.encode(motion, forKey: .motion)
        try container.encode(exposureBias, forKey: .exposureBias)
        try container.encode(backlightStops, forKey: .backlightStops)
        try container.encode(whiteBalance, forKey: .whiteBalance)
        try container.encode(focusMode, forKey: .focusMode)
        try container.encode(focusArea, forKey: .focusArea)
        try container.encode(subjectDetection, forKey: .subjectDetection)
        try container.encode(drive, forKey: .drive)
        try container.encode(metering, forKey: .metering)
        try container.encode(fileFormat, forKey: .fileFormat)
        try container.encode(timer, forKey: .timer)
    }
}

public struct SceneProfileOverride: Codable, Equatable, Sendable {
    public var policy: ExposurePolicy?
    public var aperture: ApertureIntent?
    public var motion: MotionRecipe?
    public var exposureBias: Double?
    public var backlightStops: Double?
    public var whiteBalance: WhiteBalancePolicy?
    public var focusMode: FocusMode?
    public var focusArea: FocusArea?
    public var subjectDetection: SubjectDetection?
    public var drive: DriveMode?
    public var metering: MeteringMode?
    public var fileFormat: FileFormat?
    public var timer: TimerMode?

    public init(
        policy: ExposurePolicy? = nil,
        aperture: ApertureIntent? = nil,
        motion: MotionRecipe? = nil,
        exposureBias: Double? = nil,
        backlightStops: Double? = nil,
        whiteBalance: WhiteBalancePolicy? = nil,
        focusMode: FocusMode? = nil,
        focusArea: FocusArea? = nil,
        subjectDetection: SubjectDetection? = nil,
        drive: DriveMode? = nil,
        metering: MeteringMode? = nil,
        fileFormat: FileFormat? = nil,
        timer: TimerMode? = nil
    ) {
        self.policy = policy
        self.aperture = aperture
        self.motion = motion
        self.exposureBias = exposureBias
        self.backlightStops = backlightStops
        self.whiteBalance = whiteBalance
        self.focusMode = focusMode
        self.focusArea = focusArea
        self.subjectDetection = subjectDetection
        self.drive = drive
        self.metering = metering
        self.fileFormat = fileFormat
        self.timer = timer
    }
}

extension SceneProfile {
    public func merged(with override: SceneProfileOverride?) -> SceneProfile {
        guard let override else { return self }
        var copy = self
        if let value = override.policy { copy.policy = value }
        if let value = override.aperture { copy.aperture = value }
        if let value = override.motion { copy.motion = value }
        if let value = override.exposureBias { copy.exposureBias = value }
        if let value = override.backlightStops { copy.backlightStops = value }
        if let value = override.whiteBalance { copy.whiteBalance = value }
        if let value = override.focusMode { copy.focusMode = value }
        if let value = override.focusArea { copy.focusArea = value }
        if let value = override.subjectDetection { copy.subjectDetection = value }
        if let value = override.drive { copy.drive = value }
        if let value = override.metering { copy.metering = value }
        if let value = override.fileFormat { copy.fileFormat = value }
        if let value = override.timer { copy.timer = value }
        return copy
    }
}

public struct ConditionDefaults: Codable, Equatable, Sendable {
    public var light: LightCondition
    public var weather: Weather
    public var motion: SubjectMotion
    public var support: CameraSupport
    public var focalLength: Double
    public var maxAperture: Double
    public var sensor: SensorFormat
    public var backlight: Bool
    public var stabilization: Stabilization

    public init(
        light: LightCondition,
        weather: Weather,
        motion: SubjectMotion,
        support: CameraSupport,
        focalLength: Double,
        maxAperture: Double,
        sensor: SensorFormat,
        backlight: Bool,
        stabilization: Stabilization
    ) {
        self.light = light
        self.weather = weather
        self.motion = motion
        self.support = support
        self.focalLength = focalLength
        self.maxAperture = maxAperture
        self.sensor = sensor
        self.backlight = backlight
        self.stabilization = stabilization
    }
}

public struct ConditionDefaultsOverride: Codable, Equatable, Sendable {
    public var light: LightCondition?
    public var weather: Weather?
    public var motion: SubjectMotion?
    public var support: CameraSupport?
    public var focalLength: Double?
    public var maxAperture: Double?
    public var sensor: SensorFormat?
    public var backlight: Bool?
    public var stabilization: Stabilization?

    public init(
        light: LightCondition? = nil,
        weather: Weather? = nil,
        motion: SubjectMotion? = nil,
        support: CameraSupport? = nil,
        focalLength: Double? = nil,
        maxAperture: Double? = nil,
        sensor: SensorFormat? = nil,
        backlight: Bool? = nil,
        stabilization: Stabilization? = nil
    ) {
        self.light = light
        self.weather = weather
        self.motion = motion
        self.support = support
        self.focalLength = focalLength
        self.maxAperture = maxAperture
        self.sensor = sensor
        self.backlight = backlight
        self.stabilization = stabilization
    }
}

extension ConditionDefaults {
    public func merged(with override: ConditionDefaultsOverride?) -> ConditionDefaults {
        guard let override else { return self }
        var copy = self
        if let value = override.light { copy.light = value }
        if let value = override.weather { copy.weather = value }
        if let value = override.motion { copy.motion = value }
        if let value = override.support { copy.support = value }
        if let value = override.focalLength { copy.focalLength = value }
        if let value = override.maxAperture { copy.maxAperture = value }
        if let value = override.sensor { copy.sensor = value }
        if let value = override.backlight { copy.backlight = value }
        if let value = override.stabilization { copy.stabilization = value }
        return copy
    }
}

/// Gear the photographer owns. Nil fields mean "use the scene default".
public struct GearPreference: Codable, Equatable, Hashable, Sendable {
    public var sensor: SensorFormat?
    public var stabilization: Stabilization?
    public var baseISO: Double
    public var stabilizationStops: Double?
    public var maxShutter: Double
    public var syncSpeed: Double
    public var lenses: [SavedLens]
    public var flash: FlashSetup

    public init(
        sensor: SensorFormat? = nil,
        stabilization: Stabilization? = nil,
        baseISO: Double = 100,
        stabilizationStops: Double? = nil,
        maxShutter: Double = 1.0 / 8000,
        syncSpeed: Double = 1.0 / 200,
        lenses: [SavedLens] = [],
        flash: FlashSetup = FlashSetup()
    ) {
        self.sensor = sensor
        self.stabilization = stabilization
        self.baseISO = baseISO
        self.stabilizationStops = stabilizationStops
        self.maxShutter = maxShutter
        self.syncSpeed = syncSpeed
        self.lenses = lenses
        self.flash = flash
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sensor = try container.decodeIfPresent(SensorFormat.self, forKey: .sensor)
        stabilization = try container.decodeIfPresent(Stabilization.self, forKey: .stabilization)
        baseISO = try container.decodeIfPresent(Double.self, forKey: .baseISO) ?? 100
        stabilizationStops = try container.decodeIfPresent(Double.self, forKey: .stabilizationStops)
        maxShutter = try container.decodeIfPresent(Double.self, forKey: .maxShutter) ?? (1.0 / 8000)
        syncSpeed = try container.decodeIfPresent(Double.self, forKey: .syncSpeed) ?? (1.0 / 200)
        lenses = try container.decodeIfPresent([SavedLens].self, forKey: .lenses) ?? []
        flash = try container.decodeIfPresent(FlashSetup.self, forKey: .flash) ?? FlashSetup()
    }
}

public struct ShootingRequest: Codable, Equatable, Hashable, Sendable {
    public var sceneID: String
    public var variantID: String?
    public var light: LightCondition
    public var weather: Weather
    public var motion: SubjectMotion
    public var support: CameraSupport
    public var focalLength: Double
    public var maxAperture: Double
    public var sensor: SensorFormat
    public var backlight: Bool
    public var stabilization: Stabilization
    public var baseISO: Double
    public var stabilizationStops: Double?
    public var maxShutter: Double
    public var syncSpeed: Double
    public var flash: FlashSetup
    public var lensID: String?

    public init(
        sceneID: String,
        variantID: String? = nil,
        light: LightCondition,
        weather: Weather,
        motion: SubjectMotion,
        support: CameraSupport,
        focalLength: Double,
        maxAperture: Double,
        sensor: SensorFormat,
        backlight: Bool,
        stabilization: Stabilization,
        baseISO: Double = 100,
        stabilizationStops: Double? = nil,
        maxShutter: Double = 1.0 / 8000,
        syncSpeed: Double = 1.0 / 200,
        flash: FlashSetup = FlashSetup(),
        lensID: String? = nil
    ) {
        self.sceneID = sceneID
        self.variantID = variantID
        self.light = light
        self.weather = weather
        self.motion = motion
        self.support = support
        self.focalLength = focalLength
        self.maxAperture = maxAperture
        self.sensor = sensor
        self.backlight = backlight
        self.stabilization = stabilization
        self.baseISO = baseISO
        self.stabilizationStops = stabilizationStops
        self.maxShutter = maxShutter
        self.syncSpeed = syncSpeed
        self.flash = flash
        self.lensID = lensID
    }

    public var trustedStabilizationStops: Double {
        stabilizationStops ?? stabilization.conservativeStops
    }

    public var isoScale: Double { max(baseISO, 1) / 100 }
}

// MARK: - Catalog documents

public struct LocalizedText: Equatable, Hashable, Sendable {
    public var zhHans: String
    public var en: String

    public init(zhHans: String, en: String) {
        self.zhHans = zhHans
        self.en = en
    }

    public func resolved(_ language: Language) -> String {
        switch language {
        case .zhHans:
            return zhHans
        case .en:
            return en.isEmpty ? zhHans : en
        }
    }
}

extension LocalizedText: Codable {
    private enum CodingKeys: String, CodingKey {
        case zhHans = "zh-Hans"
        case en
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        zhHans = try container.decode(String.self, forKey: .zhHans)
        en = try container.decodeIfPresent(String.self, forKey: .en) ?? ""
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(zhHans, forKey: .zhHans)
        try container.encode(en, forKey: .en)
    }
}

public enum SceneCategory: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case nature
    case people
    case places
    case detail

    public var id: String { rawValue }
}

public struct SceneVariant: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: LocalizedText
    public var summary: LocalizedText
    public var keywords: [String]
    public var pinyin: [String]
    public var defaults: ConditionDefaultsOverride?
    public var profile: SceneProfileOverride?
    public var tips: [LocalizedText]

    public init(
        id: String,
        name: LocalizedText,
        summary: LocalizedText,
        keywords: [String] = [],
        pinyin: [String] = [],
        defaults: ConditionDefaultsOverride? = nil,
        profile: SceneProfileOverride? = nil,
        tips: [LocalizedText] = []
    ) {
        self.id = id
        self.name = name
        self.summary = summary
        self.keywords = keywords
        self.pinyin = pinyin
        self.defaults = defaults
        self.profile = profile
        self.tips = tips
    }
}

/// Named `ShootingScene` so it does not collide with `SwiftUI.Scene`.
public struct ShootingScene: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var symbol: String
    public var category: SceneCategory
    public var name: LocalizedText
    public var summary: LocalizedText
    public var keywords: [String]
    public var pinyin: [String]
    public var defaults: ConditionDefaults
    public var profile: SceneProfile
    public var variants: [SceneVariant]
    public var tips: [LocalizedText]

    public init(
        id: String,
        symbol: String,
        category: SceneCategory,
        name: LocalizedText,
        summary: LocalizedText,
        keywords: [String],
        pinyin: [String],
        defaults: ConditionDefaults,
        profile: SceneProfile,
        variants: [SceneVariant] = [],
        tips: [LocalizedText] = []
    ) {
        self.id = id
        self.symbol = symbol
        self.category = category
        self.name = name
        self.summary = summary
        self.keywords = keywords
        self.pinyin = pinyin
        self.defaults = defaults
        self.profile = profile
        self.variants = variants
        self.tips = tips
    }

    public func variant(id: String?) -> SceneVariant? {
        if let id, let match = variants.first(where: { $0.id == id }) {
            return match
        }
        return variants.first
    }

    public func resolvedProfile(variantID: String?) -> SceneProfile {
        profile.merged(with: variant(id: variantID)?.profile)
    }

    /// Scene defaults, then variant, then preset, then the photographer's saved body.
    public func makeRequest(
        variantID: String? = nil,
        gear: GearPreference = GearPreference(),
        preset: SearchPreset? = nil
    ) -> ShootingRequest {
        let chosenVariant = preset?.variantID ?? variantID
        var conditions = defaults.merged(with: variant(id: chosenVariant)?.defaults)
        if let apply = preset?.apply {
            conditions = conditions.merged(with: apply)
        }
        if let sensor = gear.sensor {
            conditions.sensor = sensor
        }
        if let stabilization = gear.stabilization {
            conditions.stabilization = stabilization
        }
        var request = ShootingRequest(
            sceneID: id,
            variantID: variant(id: chosenVariant)?.id,
            light: conditions.light,
            weather: conditions.weather,
            motion: conditions.motion,
            support: conditions.support,
            focalLength: conditions.focalLength,
            maxAperture: conditions.maxAperture,
            sensor: conditions.sensor,
            backlight: conditions.backlight,
            stabilization: conditions.stabilization,
            baseISO: gear.baseISO,
            stabilizationStops: gear.stabilizationStops,
            maxShutter: gear.maxShutter,
            syncSpeed: gear.syncSpeed,
            flash: gear.flash
        )
        request.flash.enabled = false
        if let lens = gear.lenses.first {
            request.apply(lens: lens)
        }
        return request
    }
}

public struct SearchPreset: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var title: LocalizedText
    public var detail: LocalizedText
    public var keywords: [String]
    public var pinyin: [String]
    public var sceneID: String
    public var variantID: String?
    public var apply: ConditionDefaultsOverride?

    public init(
        id: String,
        title: LocalizedText,
        detail: LocalizedText,
        keywords: [String],
        pinyin: [String],
        sceneID: String,
        variantID: String? = nil,
        apply: ConditionDefaultsOverride? = nil
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.keywords = keywords
        self.pinyin = pinyin
        self.sceneID = sceneID
        self.variantID = variantID
        self.apply = apply
    }
}

public struct SceneCatalog: Codable, Equatable, Sendable {
    public var scenes: [ShootingScene]
    public var presets: [SearchPreset]

    public init(scenes: [ShootingScene], presets: [SearchPreset]) {
        self.scenes = scenes
        self.presets = presets
    }

    public func scene(id: String) -> ShootingScene? {
        scenes.first { $0.id == id }
    }

    public func preset(id: String) -> SearchPreset? {
        presets.first { $0.id == id }
    }

    public func scenes(in category: SceneCategory) -> [ShootingScene] {
        scenes.filter { $0.category == category }
    }
}

// MARK: - Recommendation

public enum ParameterGroup: String, Codable, CaseIterable, Hashable, Sendable {
    case exposure
    case focus
    case capture
    case body
    case file
}

public struct ParameterAdvice: Identifiable, Equatable, Sendable {
    public var id: String
    public var group: ParameterGroup
    public var title: String
    public var value: String
    public var reason: String

    public init(id: String, group: ParameterGroup, title: String, value: String, reason: String) {
        self.id = id
        self.group = group
        self.title = title
        self.value = value
        self.reason = reason
    }
}

public struct PhotoWarning: Identifiable, Equatable, Sendable {
    public enum Severity: String, Equatable, Sendable {
        case info
        case caution
        case serious
    }

    public var id: String
    public var severity: Severity
    public var message: String

    public init(id: String, severity: Severity, message: String) {
        self.id = id
        self.severity = severity
        self.message = message
    }
}

public struct ExposureSetting: Equatable, Hashable, Sendable {
    public var aperture: Double
    public var shutter: Double
    public var iso: Double

    public init(aperture: Double, shutter: Double, iso: Double) {
        self.aperture = aperture
        self.shutter = shutter
        self.iso = iso
    }
}

public enum ExposureParameter: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case aperture
    case shutter
    case iso

    public var id: String { rawValue }
}

/// Numbers the trade-off view needs in order to warn after the user edits a setting.
public struct ExposureContext: Equatable, Sendable {
    public var lensMaxAperture: Double
    public var slowestAperture: Double
    public var fastestShutter: Double
    public var slowestShutter: Double
    public var minISO: Double
    public var maxISO: Double
    public var motionLongest: Double?
    public var stabilityLongest: Double?
    public var starLongest: Double?
    public var diffractionAperture: Double
    public var creativeAperture: Double
    public var wantsDeepDOF: Bool
    public var cleanISO: Double
    public var noisyISO: Double
    public var highlightSensitive: Bool
    public var handheld: Bool

    public init(
        lensMaxAperture: Double,
        slowestAperture: Double = 22,
        fastestShutter: Double = 1.0 / 8000,
        slowestShutter: Double = 30,
        minISO: Double = 100,
        maxISO: Double = 51200,
        motionLongest: Double? = nil,
        stabilityLongest: Double? = nil,
        starLongest: Double? = nil,
        diffractionAperture: Double,
        creativeAperture: Double,
        wantsDeepDOF: Bool,
        cleanISO: Double,
        noisyISO: Double,
        highlightSensitive: Bool,
        handheld: Bool
    ) {
        self.lensMaxAperture = lensMaxAperture
        self.slowestAperture = slowestAperture
        self.fastestShutter = fastestShutter
        self.slowestShutter = slowestShutter
        self.minISO = minISO
        self.maxISO = maxISO
        self.motionLongest = motionLongest
        self.stabilityLongest = stabilityLongest
        self.starLongest = starLongest
        self.diffractionAperture = diffractionAperture
        self.creativeAperture = creativeAperture
        self.wantsDeepDOF = wantsDeepDOF
        self.cleanISO = cleanISO
        self.noisyISO = noisyISO
        self.highlightSensitive = highlightSensitive
        self.handheld = handheld
    }
}

public struct ExposureTradeoff: Equatable, Sendable {
    public var setting: ExposureSetting
    /// Positive means the edited exposure is brighter than the recommendation, in stops.
    public var brightnessDeltaStops: Double
    public var compensatedWith: ExposureParameter?
    public var warnings: [PhotoWarning]

    public init(
        setting: ExposureSetting,
        brightnessDeltaStops: Double,
        compensatedWith: ExposureParameter?,
        warnings: [PhotoWarning]
    ) {
        self.setting = setting
        self.brightnessDeltaStops = brightnessDeltaStops
        self.compensatedWith = compensatedWith
        self.warnings = warnings
    }
}

public struct Recommendation: Equatable, Sendable {
    public var sceneTitle: String
    public var variantTitle: String?
    public var mode: ShootingMode
    public var usesAutoISO: Bool
    public var exposure: ExposureSetting
    public var autoISOMin: Double?
    public var autoISOMax: Double?
    public var exposureCompensation: Double
    public var targetEV: Double
    public var achievedEV: Double
    public var parameters: [ParameterAdvice]
    public var tips: [String]
    public var warnings: [PhotoWarning]
    public var context: ExposureContext
    public var summary: String
    public var bracket: BracketPlan?
    public var histogram: [Double]
    public var flash: FlashAdvice?

    /// Positive means the rounded settings are brighter than the target exposure.
    public var exposureErrorStops: Double { targetEV - achievedEV }

    public init(
        sceneTitle: String,
        variantTitle: String?,
        mode: ShootingMode,
        usesAutoISO: Bool,
        exposure: ExposureSetting,
        autoISOMin: Double?,
        autoISOMax: Double?,
        exposureCompensation: Double,
        targetEV: Double,
        achievedEV: Double,
        parameters: [ParameterAdvice],
        tips: [String],
        warnings: [PhotoWarning],
        context: ExposureContext,
        summary: String,
        bracket: BracketPlan? = nil,
        histogram: [Double] = [],
        flash: FlashAdvice? = nil
    ) {
        self.sceneTitle = sceneTitle
        self.variantTitle = variantTitle
        self.mode = mode
        self.usesAutoISO = usesAutoISO
        self.exposure = exposure
        self.autoISOMin = autoISOMin
        self.autoISOMax = autoISOMax
        self.exposureCompensation = exposureCompensation
        self.targetEV = targetEV
        self.achievedEV = achievedEV
        self.parameters = parameters
        self.tips = tips
        self.warnings = warnings
        self.context = context
        self.summary = summary
        self.bracket = bracket
        self.histogram = histogram
        self.flash = flash
    }

    public func parameter(_ id: String) -> ParameterAdvice? {
        parameters.first { $0.id == id }
    }
}
