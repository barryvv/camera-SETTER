import Foundation

public extension LightCondition {
    var title: Loc {
        switch self {
        case .harshNoon: return Loc(zh: "正午强光", en: "Harsh noon")
        case .brightDay: return Loc(zh: "明亮白天", en: "Bright day")
        case .goldenHour: return Loc(zh: "黄金时刻", en: "Golden hour")
        case .overcast: return Loc(zh: "阴天", en: "Overcast")
        case .blueHour: return Loc(zh: "蓝调时刻", en: "Blue hour")
        case .night: return Loc(zh: "夜晚", en: "Night")
        case .darkSky: return Loc(zh: "暗夜（无月）", en: "Dark sky")
        case .indoorBright: return Loc(zh: "室内明亮", en: "Bright indoor")
        case .indoorDim: return Loc(zh: "室内昏暗", en: "Dim indoor")
        }
    }
}

public extension Weather {
    var title: Loc {
        switch self {
        case .clear: return Loc(zh: "晴", en: "Clear")
        case .cloudy: return Loc(zh: "多云", en: "Cloudy")
        case .rain: return Loc(zh: "雨", en: "Rain")
        case .snow: return Loc(zh: "雪", en: "Snow")
        case .fog: return Loc(zh: "雾", en: "Fog")
        }
    }
}

public extension SubjectMotion {
    var title: Loc {
        switch self {
        case .still: return Loc(zh: "静止", en: "Still")
        case .slow: return Loc(zh: "慢速", en: "Slow")
        case .fast: return Loc(zh: "快速", en: "Fast")
        }
    }
}

public extension CameraSupport {
    var title: Loc {
        switch self {
        case .handheld: return Loc(zh: "手持", en: "Handheld")
        case .tripod: return Loc(zh: "脚架", en: "Tripod")
        }
    }
}

public extension SensorFormat {
    var title: Loc {
        switch self {
        case .fullFrame: return Loc(zh: "全画幅", en: "Full frame")
        case .apsc: return Loc(zh: "APS-C", en: "APS-C")
        case .m43: return Loc(zh: "M4/3", en: "Micro Four Thirds")
        }
    }
}

public extension Stabilization {
    var title: Loc {
        switch self {
        case .off: return Loc(zh: "无", en: "None")
        case .optical: return Loc(zh: "镜头", en: "Lens")
        case .ibis: return Loc(zh: "机身", en: "IBIS")
        case .both: return Loc(zh: "双防抖", en: "Both")
        }
    }
}

public extension ExposureParameter {
    var title: Loc {
        switch self {
        case .aperture: return Loc(zh: "光圈", en: "Aperture")
        case .shutter: return Loc(zh: "快门", en: "Shutter")
        case .iso: return Loc(zh: "ISO", en: "ISO")
        }
    }
}

public extension ParameterGroup {
    var title: Loc {
        switch self {
        case .exposure: return Loc(zh: "曝光", en: "Exposure")
        case .focus: return Loc(zh: "对焦", en: "Focus")
        case .capture: return Loc(zh: "拍摄", en: "Capture")
        case .body: return Loc(zh: "机身", en: "Body")
        case .file: return Loc(zh: "文件", en: "File")
        }
    }
}

public extension SceneCategory {
    var title: Loc {
        switch self {
        case .nature: return Loc(zh: "自然", en: "Nature")
        case .people: return Loc(zh: "人物", en: "People")
        case .places: return Loc(zh: "风光与城市", en: "Places")
        case .detail: return Loc(zh: "近景与特殊", en: "Detail")
        }
    }
}

public extension Language {
    var shortTitle: Loc {
        switch self {
        case .zhHans: return Loc(zh: "中文", en: "中文")
        case .en: return Loc(zh: "EN", en: "EN")
        }
    }
}

public enum UICopy {
    public static let appName = Loc(zh: "镜参", en: "Jingcan")
    public static let subtitle = Loc(zh: "无反相机拍摄参数参考", en: "Mirrorless settings reference")
    public static let tagline = Loc(
        zh: "先选场景，再对上光线。每一档参数都告诉你为什么。",
        en: "Pick a scene, match the light. Every setting comes with a reason."
    )
    public static let searchPlaceholder = Loc(zh: "搜索场景或关键词，如飞鸟、逆光人像、雪景", en: "Search scenes or keywords, such as birds in flight")
    public static let searchEmpty = Loc(zh: "没有匹配的场景。试试「飞鸟」「烟花」或拼音 feiniao。", en: "No matching scene. Try birds in flight, fireworks, or the pinyin feiniao.")
    public static let recommend = Loc(zh: "查看推荐参数", en: "See recommended settings")
    public static let reset = Loc(zh: "恢复推荐", en: "Reset")
    public static let keepExposure = Loc(zh: "保持曝光不变", en: "Keep the same exposure")
    public static let compensateWith = Loc(zh: "用哪一项补偿", en: "Compensate with")
    public static let sectionEnvironment = Loc(zh: "环境", en: "Conditions")
    public static let sectionGear = Loc(zh: "镜头与机身", en: "Lens and body")
    public static let sectionVariant = Loc(zh: "拍法", en: "Approach")
    public static let fieldFocal = Loc(zh: "焦距", en: "Focal length")
    public static let fieldMaxAperture = Loc(zh: "镜头最大光圈", en: "Maximum aperture")
    public static let fieldSensor = Loc(zh: "画幅", en: "Sensor")
    public static let fieldStabilization = Loc(zh: "防抖硬件", en: "Stabilization hardware")
    public static let fieldSupport = Loc(zh: "支撑", en: "Support")
    public static let fieldMotion = Loc(zh: "主体动态", en: "Subject motion")
    public static let fieldLight = Loc(zh: "光线", en: "Light")
    public static let fieldWeather = Loc(zh: "天气", en: "Weather")
    public static let backlight = Loc(zh: "逆光", en: "Backlight")
    public static let gearTitle = Loc(zh: "记住我的机身", en: "Remember my camera")
    public static let gearNote = Loc(
        zh: "画幅和防抖硬件会带到每个场景。防抖开不开，由推荐结果按脚架或手持来决定。",
        en: "Sensor, stabilization, base ISO, and saved lenses carry into every scene. The recommendation still decides whether stabilization should be on."
    )
    public static let gearButton = Loc(zh: "器材", en: "Gear")
    public static let done = Loc(zh: "完成", en: "Done")
    public static let adjust = Loc(zh: "手动微调", en: "Adjust by hand")
    public static let adjustNote = Loc(
        zh: "改一档光圈、快门或 ISO。打开“保持曝光”后，另一项会跟着变，并显示还差几档。",
        en: "Change aperture, shutter, or ISO. With exposure locked, another dial follows and any leftover stops are shown."
    )
    public static let tips = Loc(zh: "提示", en: "Notes")
    public static let why = Loc(zh: "为什么这么设", en: "Why these settings")
    public static let sceneBadge = Loc(zh: "场景", en: "Scene")
    public static let presetBadge = Loc(zh: "组合", en: "Setup")
    public static let disclaimer = Loc(
        zh: "推荐值是起点，以直方图为准。基础 ISO 默认 100，可在器材里改。防抖默认按保守档数，也可以改成你实测的档数。APS-C 按 1.5 倍裁切。闪光按你填的指数计算。",
        en: "Use this as a starting point, then check the histogram. The default base ISO is 100, stabilization credit stays conservative unless you enter your own stops, and APS-C is treated as a 1.5× crop. Flash numbers assume the guide number you entered."
    )
    public static let wider = Loc(zh: "开大", en: "Open")
    public static let smaller = Loc(zh: "收小", en: "Stop down")
    public static let slower = Loc(zh: "更慢", en: "Slower")
    public static let faster = Loc(zh: "更快", en: "Faster")
    public static let lower = Loc(zh: "降低", en: "Lower")
    public static let higher = Loc(zh: "提高", en: "Higher")
    public static let saveGear = Loc(zh: "保存", en: "Save")
    public static let cancel = Loc(zh: "取消", en: "Cancel")
    public static let deleteFavorite = Loc(zh: "删除", en: "Delete")
    public static let onCamera = Loc(zh: "机顶", en: "On camera")
    public static let offCamera = Loc(zh: "离机", en: "Off camera")
    public static let lensWide = Loc(zh: "广角", en: "Wide")
    public static let lensTele = Loc(zh: "长焦", en: "Tele")
    public static let lensWideAperture = Loc(zh: "广角光圈", en: "Wide aperture")
    public static let lensTeleAperture = Loc(zh: "长焦光圈", en: "Tele aperture")
    public static let deltaEven = Loc(zh: "曝光与推荐一致", en: "Exposure matches the recommendation")
    public static let missingScene = Loc(zh: "找不到这个场景。", en: "That scene is missing.")
    public static let language = Loc(zh: "语言", en: "Language")
    public static let favorites = Loc(zh: "收藏", en: "Saved setups")
    public static let saveFavorite = Loc(zh: "收藏这组", en: "Save this setup")
    public static let favoriteSaved = Loc(zh: "已收藏", en: "Saved")
    public static let lenses = Loc(zh: "我的镜头", en: "My lenses")
    public static let addLens = Loc(zh: "添加镜头", en: "Add a lens")
    public static let lensName = Loc(zh: "镜头名称", en: "Lens name")
    public static let baseISO = Loc(zh: "基础 ISO", en: "Base ISO")
    public static let trustedStops = Loc(zh: "实测防抖档数", en: "Measured stabilization stops")
    public static let maxShutter = Loc(zh: "最高快门", en: "Fastest shutter")
    public static let syncSpeed = Loc(zh: "闪光同步速度", en: "Flash sync speed")
    public static let flash = Loc(zh: "闪光灯", en: "Flash")
    public static let flashOn = Loc(zh: "使用闪光", en: "Use flash")
    public static let guideNumber = Loc(zh: "闪光指数（ISO 100，米）", en: "Guide number (ISO 100, meters)")
    public static let flashDistance = Loc(zh: "闪光到主体（米）", en: "Flash-to-subject distance (m)")
    public static let modifier = Loc(zh: "柔光损失（档）", en: "Modifier loss (stops)")
    public static let bracket = Loc(zh: "包围曝光", en: "Bracketing")
    public static let histogram = Loc(zh: "示意直方图", en: "Exposure sketch")
    public static let histogramNote = Loc(
        zh: "这是按推荐曝光画的示意，不是相机测到的直方图。",
        en: "This sketch follows the recommended exposure. It is not a histogram read from the camera."
    )
    public static let highSpeedSync = Loc(zh: "高速同步", en: "HSS")
    public static let useLens = Loc(zh: "使用镜头", en: "Use lens")
    public static let noLens = Loc(zh: "不指定镜头", en: "No saved lens")

    public static func equivalent(_ millimeters: Int) -> Loc {
        Loc(zh: "等效 \(millimeters) mm", en: "\(millimeters) mm equivalent")
    }

    public static func brighter(_ stops: String) -> Loc {
        Loc(zh: "比推荐亮 \(stops) 档", en: "\(stops) stops brighter than recommended")
    }

    public static func darker(_ stops: String) -> Loc {
        Loc(zh: "比推荐暗 \(stops) 档", en: "\(stops) stops darker than recommended")
    }

    public static func autoISO(min: Int, max: Int) -> Loc {
        Loc(zh: "自动 ISO \(min)–\(max)", en: "Auto ISO \(min)–\(max)")
    }
}
