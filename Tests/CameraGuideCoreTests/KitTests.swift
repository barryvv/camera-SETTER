import XCTest
@testable import CameraGuideCore

final class KitTests: XCTestCase {
    private let catalog: SceneCatalog = {
        try! SceneCatalog.loadBundled()
    }()

    func testBaseISOShiftsTheWholeExposure() {
        let scene = catalog.scene(id: "landscape")!
        var request = scene.makeRequest()
        request.light = .harshNoon
        request.weather = .clear
        request.support = .tripod
        request.sensor = .fullFrame
        request.baseISO = 200
        let rec = RulesEngine(catalog: catalog).recommend(request)
        XCTAssertEqual(rec.exposure.iso, 200, accuracy: 1)
        XCTAssertEqual(rec.exposure.aperture, 8, accuracy: 0.2)
        XCTAssertEqual(rec.exposure.shutter, 1.0 / 1000, accuracy: 0.0003)
        XCTAssertEqual(rec.exposureErrorStops, 0, accuracy: 0.4)
    }

    func testBodyMaxShutterStopsAFasterRecommendation() {
        let targetEV = ExposureMath.meteredEV(aperture: 4, shutter: 1.0 / 8000, iso: 100)
        let limited = KitMath.respectMaxShutter(
            aperture: 4,
            shutter: 1.0 / 8000,
            iso: 100,
            maxShutter: 1.0 / 4000,
            lensMax: 2.8,
            baseISO: 100,
            targetEV: targetEV
        )
        XCTAssertEqual(limited.shutter, 1.0 / 4000, accuracy: 0.00002)
        XCTAssertGreaterThan(limited.aperture, 4)
        XCTAssertEqual(limited.iso, 100, accuracy: 1)
    }

    func testLensApertureTightensTowardTheLongEnd() {
        let lens = SavedLens(name: "70-200", focalMin: 70, focalMax: 200, apertureWide: 2.8, apertureTele: 4)
        XCTAssertEqual(lens.maxAperture(at: 70), 2.8, accuracy: 0.05)
        XCTAssertEqual(lens.maxAperture(at: 200), 4, accuracy: 0.05)
        XCTAssertGreaterThan(lens.maxAperture(at: 135), 2.8)
    }

    func testFlashFillIsOneStopUnderAMatch() {
        let setup = FlashSetup(enabled: true, placement: .onCamera, guideNumber: 40, distanceMeters: 2.5, modifierStops: 0)
        let advice = KitMath.flashAdvice(setup: setup, aperture: 2, shutter: 1.0 / 200, iso: 100, syncSpeed: 1.0 / 200, language: .zhHans)
        XCTAssertNotNil(advice)
        XCTAssertEqual(advice!.fullPowerAperture, 16, accuracy: 0.2)
        XCTAssertEqual(advice!.fillPowerStops, advice!.matchPowerStops + 1, accuracy: 0.05)
        XCTAssertFalse(advice!.needsHighSpeedSync)
        XCTAssertTrue(advice!.summary.contains("补光"))
        let fast = KitMath.flashAdvice(setup: setup, aperture: 2, shutter: 1.0 / 250, iso: 100, syncSpeed: 1.0 / 200, language: .zhHans)
        XCTAssertEqual(fast?.needsHighSpeedSync, true)
    }

    func testBacklitPortraitGetsABracketAndAHistogram() {
        let scene = catalog.scene(id: "portrait")!
        var request = scene.makeRequest()
        request.backlight = true
        let rec = RulesEngine(catalog: catalog).recommend(request)
        XCTAssertEqual(rec.bracket?.frames, 3)
        XCTAssertEqual(rec.histogram.count, 24)
        XCTAssertEqual(rec.histogram.max() ?? 0, 1, accuracy: 0.001)
    }

    func testBirdsAreNotBracketedByDefault() {
        let rec = RulesEngine(catalog: catalog).recommend(catalog.scene(id: "birds")!.makeRequest(variantID: "flight"))
        XCTAssertNil(rec.bracket)
    }
}
