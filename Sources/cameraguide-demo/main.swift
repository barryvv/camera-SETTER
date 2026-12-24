import CameraGuideCore
import Foundation

let catalog = try SceneCatalog.loadBundled()
let engine = RulesEngine(catalog: catalog, language: .zhHans)

func show(_ title: String, _ request: ShootingRequest) {
    let recommendation = engine.recommend(request)
    let exposure = recommendation.exposure
    print("=== \(title) ===")
    print(recommendation.summary)
    print(
        "\(recommendation.mode.letter)  \(ExposureFormat.aperture(exposure.aperture))  \(ExposureFormat.shutter(exposure.shutter))  \(ExposureFormat.iso(exposure.iso))  EC \(ExposureFormat.signedStops(recommendation.exposureCompensation))"
    )
    for parameter in recommendation.parameters where ["mode", "aperture", "shutter", "iso", "exposureCompensation", "focusMode"].contains(parameter.id) {
        print("- \(parameter.title): \(parameter.value)")
        print("  \(parameter.reason)")
    }
    for warning in recommendation.warnings {
        print("! \(warning.message)")
    }
    print("")
}

let birds = catalog.scene(id: "birds")!
show("飞鸟 · 正午", birds.makeRequest(variantID: "flight"))
show("栖鸟 · 正午", birds.makeRequest(variantID: "perched"))

var portrait = catalog.scene(id: "portrait")!.makeRequest()
portrait.backlight = true
show("逆光人像", portrait)

var landscape = catalog.scene(id: "landscape")!.makeRequest()
landscape.light = .harshNoon
landscape.support = .tripod
show("风景脚架正午", landscape)

show("星空", catalog.scene(id: "night")!.makeRequest(variantID: "astro"))
show("月亮", catalog.scene(id: "night")!.makeRequest(variantID: "moon"))
show("室内昏暗", catalog.scene(id: "indoor")!.makeRequest())
show("婚礼宴会", catalog.scene(id: "wedding")!.makeRequest(variantID: "reception"))
show("烟花", catalog.scene(id: "fireworks")!.makeRequest())
