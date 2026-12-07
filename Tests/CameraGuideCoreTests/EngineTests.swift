import XCTest
@testable import CameraGuideCore

final class EngineTests: XCTestCase {
    private let catalog: SceneCatalog = {
        do {
            return try SceneCatalog.loadBundled()
        } catch {
            XCTFail("Catalog failed to load: \(error)")
            return SceneCatalog(scenes: [], presets: [])
        }
    }()

    private var engine: RulesEngine {
        RulesEngine(catalog: catalog, language: .zhHans)
    }

    private func request(_ sceneID: String, variant: String? = nil, _ edit: (inout ShootingRequest) -> Void = { _ in }) -> ShootingRequest {
        let scene = catalog.scene(id: sceneID)
        XCTAssertNotNil(scene, sceneID)
        var request = scene?.makeRequest(variantID: variant) ?? ShootingRequest(
            sceneID: sceneID,
            light: .harshNoon,
            weather: .clear,
            motion: .still,
            support: .tripod,
            focalLength: 50,
            maxAperture: 2.8,
            sensor: .fullFrame,
            backlight: false,
            stabilization: .off
        )
        edit(&request)
        return request
    }

    private func recommend(_ sceneID: String, variant: String? = nil, _ edit: (inout ShootingRequest) -> Void = { _ in }) -> Recommendation {
        engine.recommend(request(sceneID, variant: variant, edit))
    }

    func testCatalogCoversTheScenes() throws {
        let ids = Set(catalog.scenes.map(\.id))
        for required in ["birds", "wildlife", "wedding", "landscape", "street", "indoor", "night", "portrait", "sports", "food", "architecture", "fireworks"] {
            XCTAssertTrue(ids.contains(required), required)
        }
        let birds = try XCTUnwrap(catalog.scene(id: "birds"))
        XCTAssertEqual(birds.variants.map(\.id), ["flight", "perched"])
        XCTAssertGreaterThanOrEqual(catalog.presets.count, 8)
    }

    func testSunny16LandscapeOnTripod() {
        let rec = recommend("landscape") { request in
            request.light = .harshNoon
            request.weather = .clear
            request.support = .tripod
            request.focalLength = 24
            request.maxAperture = 4
            request.sensor = .fullFrame
            request.motion = .still
            request.backlight = false
        }
        XCTAssertEqual(rec.mode, .manual)
        XCTAssertFalse(rec.usesAutoISO)
        XCTAssertEqual(rec.exposure.iso, 100, accuracy: 1)
        XCTAssertEqual(rec.exposure.aperture, 8, accuracy: 0.2)
        XCTAssertEqual(rec.exposure.shutter, 1.0 / 500, accuracy: 0.0004)
        XCTAssertEqual(rec.exposureCompensation, 0, accuracy: 0.01)
        XCTAssertEqual(rec.exposureErrorStops, 0, accuracy: 0.35)
        XCTAssertEqual(rec.parameter("stabilization")?.value.contains("关闭"), true)
        XCTAssertEqual(rec.parameter("mode")?.reason.isEmpty, false)
    }

    func testRainIsAtLeastAStopDarkerThanNoon() {
        let clear = recommend("landscape") {
            $0.light = .harshNoon
            $0.weather = .clear
            $0.support = .tripod
            $0.sensor = .fullFrame
        }
        let rain = recommend("landscape") {
            $0.light = .harshNoon
            $0.weather = .rain
            $0.support = .tripod
            $0.sensor = .fullFrame
        }
        XCTAssertGreaterThan(rain.exposure.shutter, clear.exposure.shutter * 2)
    }

    func testBirdInFlightIsFasterThanPerched() {
        let flight = recommend("birds", variant: "flight") {
            $0.light = .harshNoon
            $0.weather = .clear
            $0.focalLength = 400
            $0.maxAperture = 5.6
            $0.sensor = .fullFrame
            $0.support = .handheld
            $0.motion = .fast
        }
        let perched = recommend("birds", variant: "perched") {
            $0.light = .harshNoon
            $0.weather = .clear
            $0.focalLength = 400
            $0.maxAperture = 5.6
            $0.sensor = .fullFrame
            $0.support = .handheld
            $0.motion = .slow
        }
        XCTAssertLessThanOrEqual(flight.exposure.shutter, 1.0 / 2000)
        XCTAssertGreaterThanOrEqual(flight.exposure.shutter, 1.0 / 8000)
        XCTAssertLessThan(flight.exposure.shutter, perched.exposure.shutter)
        XCTAssertEqual(flight.mode, .manual)
        XCTAssertTrue(flight.usesAutoISO)
        XCTAssertEqual(flight.parameter("focusMode")?.value.contains("AF-C"), true)
        XCTAssertEqual(flight.parameter("drive")?.value.contains("高速"), true)
        XCTAssertEqual(flight.parameter("subjectDetection")?.value.contains("动物眼"), true)
        XCTAssertEqual(perched.parameter("drive")?.value.contains("低速"), true)
    }

    func testCropFactorRaisesBirdShutterWhenLightDoesNotCapBoth() {
        let fullFrame = recommend("birds", variant: "flight") {
            $0.light = .goldenHour
            $0.weather = .clear
            $0.focalLength = 400
            $0.maxAperture = 5.6
            $0.sensor = .fullFrame
            $0.motion = .fast
            $0.support = .handheld
        }
        let crop = recommend("birds", variant: "flight") {
            $0.light = .goldenHour
            $0.weather = .clear
            $0.focalLength = 400
            $0.maxAperture = 5.6
            $0.sensor = .apsc
            $0.motion = .fast
            $0.support = .handheld
        }
        XCTAssertLessThan(crop.exposure.shutter, fullFrame.exposure.shutter)
    }

    func testIndoorDimRaisesISO() {
        let rec = recommend("indoor") {
            $0.light = .indoorDim
            $0.focalLength = 35
            $0.maxAperture = 1.8
            $0.sensor = .fullFrame
            $0.support = .handheld
            $0.motion = .slow
            $0.stabilization = .off
        }
        XCTAssertGreaterThanOrEqual(rec.exposure.iso, 800)
        XCTAssertLessThanOrEqual(rec.exposure.aperture, 2.0)
        XCTAssertEqual(rec.mode, .aperture)
        XCTAssertEqual(rec.exposureErrorStops, 0, accuracy: 0.4)
    }

    func testBacklightPortraitAddsAboutOneAndAThirdAndDoesNotDoubleCount() {
        let plain = recommend("portrait") {
            $0.light = .goldenHour
            $0.weather = .clear
            $0.backlight = false
            $0.focalLength = 85
            $0.maxAperture = 1.8
            $0.motion = .still
            $0.support = .handheld
        }
        let back = recommend("portrait") {
            $0.light = .goldenHour
            $0.weather = .clear
            $0.backlight = true
            $0.focalLength = 85
            $0.maxAperture = 1.8
            $0.motion = .still
            $0.support = .handheld
        }
        XCTAssertEqual(back.exposureCompensation, 1.3, accuracy: 0.05)
        XCTAssertEqual(plain.exposureCompensation, 0, accuracy: 0.05)
        let brighter = plain.achievedEV - back.achievedEV
        XCTAssertEqual(brighter, 1.3, accuracy: 0.45)
        XCTAssertLessThan(brighter, 2.0)
    }

    func testSnowManualDoesNotBakeMeterBias() {
        let rec = recommend("landscape") {
            $0.light = .harshNoon
            $0.weather = .snow
            $0.support = .tripod
            $0.sensor = .fullFrame
            $0.backlight = false
        }
        XCTAssertEqual(rec.exposureCompensation, 0, accuracy: 0.01)
        XCTAssertEqual(rec.achievedEV, 15.3, accuracy: 0.45)
        let blob = (rec.tips + rec.parameters.map(\.reason)).joined()
        XCTAssertTrue(blob.contains("+1.0"))
    }

    func testSnowAutoCompensationIsNotAlsoBakedIntoExposure() {
        let snow = recommend("street", variant: "context") {
            $0.light = .overcast
            $0.weather = .snow
            $0.support = .handheld
            $0.sensor = .fullFrame
            $0.backlight = false
        }
        let clear = recommend("street", variant: "context") {
            $0.light = .overcast
            $0.weather = .clear
            $0.support = .handheld
            $0.sensor = .fullFrame
            $0.backlight = false
        }
        XCTAssertEqual(snow.exposureCompensation, 1.0, accuracy: 0.05)
        XCTAssertEqual(clear.exposureCompensation, 0, accuracy: 0.05)
        XCTAssertEqual(snow.achievedEV - clear.achievedEV, 0.3, accuracy: 0.4)
    }

    func testTripodTurnsStabilizationOffAndHandheldUsesIt() {
        let tripod = recommend("landscape") { $0.support = .tripod; $0.stabilization = .ibis }
        let hand = recommend("portrait") { $0.support = .handheld; $0.stabilization = .ibis }
        XCTAssertEqual(tripod.parameter("stabilization")?.value.contains("关闭"), true)
        XCTAssertEqual(hand.parameter("stabilization")?.value.contains("开启"), true)
    }

    func testIBISLowersNightISO() {
        let off = recommend("night", variant: "city") {
            $0.support = .handheld
            $0.stabilization = .off
            $0.light = .night
            $0.weather = .clear
            $0.focalLength = 35
            $0.maxAperture = 1.8
            $0.sensor = .fullFrame
            $0.motion = .still
        }
        let ibis = recommend("night", variant: "city") {
            $0.support = .handheld
            $0.stabilization = .ibis
            $0.light = .night
            $0.weather = .clear
            $0.focalLength = 35
            $0.maxAperture = 1.8
            $0.sensor = .fullFrame
            $0.motion = .still
        }
        XCTAssertLessThan(ibis.exposure.iso, off.exposure.iso)
        XCTAssertGreaterThan(ibis.exposure.shutter, off.exposure.shutter)
    }

    func testAstro400RuleOnATripod() {
        let rec = recommend("night", variant: "astro") {
            $0.light = .darkSky
            $0.weather = .clear
            $0.support = .tripod
            $0.focalLength = 20
            $0.maxAperture = 1.8
            $0.sensor = .fullFrame
            $0.motion = .still
        }
        XCTAssertEqual(rec.exposure.shutter, 20, accuracy: 0.2)
        XCTAssertEqual(rec.exposure.aperture, 1.8, accuracy: 0.05)
        XCTAssertEqual(rec.exposure.iso, 3200, accuracy: 1)
        XCTAssertEqual(rec.parameter("focusMode")?.value.contains("MF"), true)
        XCTAssertEqual(rec.mode, .manual)
        XCTAssertFalse(rec.usesAutoISO)
        XCTAssertEqual(rec.exposureErrorStops, 0, accuracy: 0.35)
        let reason = rec.parameter("shutter")?.reason ?? ""
        XCTAssertTrue(reason.contains("400"))
    }

    func testMoonIsNotANightLandscape() {
        let rec = recommend("night", variant: "moon") {
            $0.focalLength = 400
            $0.maxAperture = 5.6
            $0.sensor = .fullFrame
            $0.support = .tripod
            $0.light = .night
        }
        XCTAssertLessThan(rec.exposure.shutter, 1.0 / 50)
        XCTAssertLessThan(rec.exposure.iso, 1600)
        XCTAssertGreaterThanOrEqual(rec.exposure.aperture, 8)
        XCTAssertEqual(rec.achievedEV, 14, accuracy: 0.4)
    }

    func testFireworksTripodIsLongAndLowISO() {
        let rec = recommend("fireworks") {
            $0.support = .tripod
            $0.maxAperture = 2.8
        }
        XCTAssertEqual(rec.exposure.iso, 100, accuracy: 1)
        XCTAssertGreaterThanOrEqual(rec.exposure.shutter, 2)
        XCTAssertEqual(rec.exposure.aperture, 8, accuracy: 0.2)
        XCTAssertEqual(rec.mode, .manual)
        XCTAssertEqual(rec.parameter("stabilization")?.value.contains("关闭"), true)
    }

    func testMicroFourThirdsLandscapeDoesNotStopToF16() {
        let rec = recommend("landscape") {
            $0.sensor = .m43
            $0.support = .tripod
            $0.light = .harshNoon
            $0.maxAperture = 2.8
            $0.focalLength = 12
        }
        XCTAssertLessThanOrEqual(rec.exposure.aperture, 5.6)
        XCTAssertGreaterThanOrEqual(rec.exposure.aperture, 2.8)
    }

    func testWeddingReceptionOpensWiderThanCeremony() {
        let ceremony = recommend("wedding", variant: "ceremony")
        let reception = recommend("wedding", variant: "reception")
        XCTAssertLessThan(reception.exposure.aperture, ceremony.exposure.aperture)
        XCTAssertEqual(ceremony.parameter("fileFormat")?.value.contains("JPEG"), true)
        XCTAssertEqual(ceremony.parameter("subjectDetection")?.value.contains("人眼"), true)
    }

    func testEveryDefaultSceneHasReasonsAndASaneExposure() {
        for scene in catalog.scenes {
            let rec = engine.recommend(scene.makeRequest())
            XCTAssertFalse(rec.parameters.isEmpty, scene.id)
            let ids = Set(rec.parameters.map(\.id))
            for required in ["mode", "aperture", "shutter", "iso", "exposureCompensation", "whiteBalance", "focusMode", "drive", "metering", "stabilization", "fileFormat"] {
                XCTAssertTrue(ids.contains(required), "\(scene.id) missing \(required)")
            }
            for parameter in rec.parameters {
                XCTAssertFalse(parameter.value.isEmpty, "\(scene.id).\(parameter.id)")
                XCTAssertGreaterThan(parameter.reason.count, 8, "\(scene.id).\(parameter.id)")
            }
            XCTAssertGreaterThan(rec.exposure.aperture, 0.5)
            XCTAssertGreaterThan(rec.exposure.shutter, 0)
            XCTAssertGreaterThanOrEqual(rec.exposure.iso, 100)
            let compromised = rec.warnings.contains { $0.id == "under" || $0.id == "over" || $0.id == "astroHandheld" }
            if !compromised {
                XCTAssertEqual(rec.exposureErrorStops, 0, accuracy: 0.45, "\(scene.id) EV error \(rec.exposureErrorStops)")
            }
        }
    }

    func testEnglishCopyIsDistinct() {
        let chinese = engine.recommend(request("portrait"))
        let english = RulesEngine(catalog: catalog, language: .en).recommend(request("portrait"))
        XCTAssertNotEqual(chinese.summary, english.summary)
        XCTAssertEqual(chinese.exposure.aperture, english.exposure.aperture, accuracy: 0.01)
        XCTAssertTrue(english.parameter("mode")?.reason.lowercased().contains("aperture") ?? false)
    }
}
