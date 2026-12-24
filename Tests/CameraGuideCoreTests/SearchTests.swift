import XCTest
@testable import CameraGuideCore

final class SearchTests: XCTestCase {
    private let catalog = try! SceneCatalog.loadBundled()

    private var service: SearchService {
        SearchService(catalog: catalog, language: .zhHans)
    }

    func testEmptyQueryReturnsNothing() {
        XCTAssertTrue(service.search("   ").isEmpty)
    }

    func testChineseKeywordsFindFlightSnowFireworksAndBacklight() {
        XCTAssertEqual(service.search("飞鸟").first?.kind, .preset("birds-flight"))
        XCTAssertTrue(service.search("雪景").contains { $0.kind == .preset("snow") })
        XCTAssertTrue(service.search("烟花").contains { $0.kind == .scene("fireworks") })
        XCTAssertEqual(service.search("逆光人像").first?.kind, .preset("backlit-portrait"))
    }

    func testPinyinAndSpacedPinyin() {
        XCTAssertTrue(service.search("feiniao").contains { $0.kind == .preset("birds-flight") || $0.kind == .scene("birds") })
        XCTAssertTrue(service.search("fei niao").contains { $0.kind == .preset("birds-flight") || $0.kind == .scene("birds") })
        XCTAssertTrue(service.search("painiao").contains { $0.kind == .scene("birds") })
        XCTAssertTrue(service.search("yanhua").contains { $0.kind == .scene("fireworks") || $0.kind == .preset("fireworks-search") })
    }

    func testPresetAppliesConditions() throws {
        let preset = try XCTUnwrap(catalog.preset(id: "backlit-portrait"))
        let scene = try XCTUnwrap(catalog.scene(id: preset.sceneID))
        let request = scene.makeRequest(variantID: preset.variantID, preset: preset)
        XCTAssertTrue(request.backlight)
        XCTAssertEqual(request.light, .goldenHour)
        XCTAssertEqual(request.sceneID, "portrait")

        let snow = try XCTUnwrap(catalog.preset(id: "snow"))
        let landscape = try XCTUnwrap(catalog.scene(id: "landscape"))
        let snowRequest = landscape.makeRequest(preset: snow)
        XCTAssertEqual(snowRequest.weather, .snow)
        XCTAssertEqual(snowRequest.light, .overcast)
    }

    func testGearPreferenceOverridesSceneSensor() throws {
        let scene = try XCTUnwrap(catalog.scene(id: "landscape"))
        let request = scene.makeRequest(gear: GearPreference(sensor: .m43, stabilization: .optical))
        XCTAssertEqual(request.sensor, .m43)
        XCTAssertEqual(request.stabilization, .optical)
        XCTAssertEqual(request.focalLength, scene.defaults.focalLength, accuracy: 0.1)
    }
}
