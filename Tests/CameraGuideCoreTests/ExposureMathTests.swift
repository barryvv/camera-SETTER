import XCTest
@testable import CameraGuideCore

final class ExposureMathTests: XCTestCase {
    func testSunny16IsNearEV15() {
        let ev = ExposureMath.meteredEV(aperture: 16, shutter: 1.0 / 125, iso: 100)
        XCTAssertEqual(ev, 15, accuracy: 0.15)
    }

    func testISORoundTrip() {
        let target = 12.5
        let shutter = ExposureMath.shutter(aperture: 4, iso: 400, targetEV: target)
        let iso = ExposureMath.iso(aperture: 4, shutter: shutter, targetEV: target)
        XCTAssertEqual(iso, 400, accuracy: 0.01)
        XCTAssertEqual(ExposureMath.meteredEV(aperture: 4, shutter: shutter, iso: 400), target, accuracy: 0.01)
    }

    func testOneStopOfApertureIsOneStopOfLight() {
        let wide = ExposureSetting(aperture: 2.828427, shutter: 1.0 / 250, iso: 200)
        let stopped = ExposureSetting(aperture: 4, shutter: 1.0 / 250, iso: 200)
        XCTAssertEqual(ExposureMath.brightnessDelta(baseline: stopped, current: wide), 1, accuracy: 0.02)
    }

    func testReciprocalRuleIncludesCropAndStabilization() {
        let bare = ExposureMath.handholdShutter(focalLength: 200, crop: 1.5, stabilizationStops: 0)
        XCTAssertEqual(bare, 1.0 / 300, accuracy: 0.00001)
        let stabilized = ExposureMath.handholdShutter(focalLength: 200, crop: 1.5, stabilizationStops: 3)
        XCTAssertEqual(stabilized, 1.0 / 37.5, accuracy: 0.0001)
        XCTAssertEqual(ExposureMath.starShutterLimit(focalLength: 20, crop: 1), 20, accuracy: 0.01)
        XCTAssertEqual(ExposureMath.starShutterLimit(focalLength: 20, crop: 1.5), 400.0 / 30.0, accuracy: 0.01)
    }

    func testShutterSnapNeverGoesSlowerThanTheLimit() {
        let snapped = ExposureGrid.snapShutter(notSlowerThan: 1.0 / 300)
        XCTAssertLessThanOrEqual(snapped, 1.0 / 300)
        XCTAssertEqual(snapped, 1.0 / 320, accuracy: 0.00001)
    }

    func testCompensateApertureWithISOKeepsExposure() {
        let baseline = ExposureSetting(aperture: 4, shutter: 1.0 / 250, iso: 800)
        let context = sampleContext(lensMax: 1.8)
        let trade = ExposureAdjuster.apply(
            baseline: baseline,
            current: baseline,
            change: .aperture,
            to: 2.8,
            keepExposureEqual: true,
            compensateUsing: .iso,
            context: context,
            language: .zhHans
        )
        XCTAssertEqual(trade.setting.aperture, 2.8, accuracy: 0.05)
        XCTAssertEqual(trade.setting.iso, 400, accuracy: 1)
        XCTAssertEqual(trade.setting.shutter, baseline.shutter, accuracy: 0.000001)
        XCTAssertEqual(trade.brightnessDeltaStops, 0, accuracy: 0.2)
        XCTAssertEqual(trade.compensatedWith, .iso)
    }

    func testDoublingISOWithoutCompensationIsOneStopBrighter() {
        let baseline = ExposureSetting(aperture: 4, shutter: 1.0 / 250, iso: 400)
        let context = sampleContext(lensMax: 2.8)
        let trade = ExposureAdjuster.apply(
            baseline: baseline,
            current: baseline,
            change: .iso,
            to: 800,
            keepExposureEqual: false,
            compensateUsing: .shutter,
            context: context,
            language: .zhHans
        )
        XCTAssertEqual(trade.brightnessDeltaStops, 1, accuracy: 0.15)
        XCTAssertTrue(trade.warnings.contains { $0.id == "noise" } || trade.setting.iso <= context.cleanISO)
    }

    func testSlowShutterWarnsAboutMotion() {
        let baseline = ExposureSetting(aperture: 2.8, shutter: 1.0 / 1000, iso: 3200)
        var context = sampleContext(lensMax: 2.8)
        context.motionLongest = 1.0 / 1000
        context.handheld = true
        let trade = ExposureAdjuster.apply(
            baseline: baseline,
            current: baseline,
            change: .shutter,
            to: 1.0 / 30,
            keepExposureEqual: false,
            compensateUsing: .iso,
            context: context,
            language: .zhHans
        )
        XCTAssertTrue(trade.warnings.contains { $0.id == "motionBlur" })
        XCTAssertTrue(trade.warnings.contains { $0.message.contains("糊") })
    }

    func testCannotOpenPastTheLens() {
        let baseline = ExposureSetting(aperture: 4, shutter: 1.0 / 500, iso: 100)
        let context = sampleContext(lensMax: 4)
        let trade = ExposureAdjuster.apply(
            baseline: baseline,
            current: baseline,
            change: .aperture,
            to: 1.4,
            keepExposureEqual: false,
            compensateUsing: .shutter,
            context: context,
            language: .zhHans
        )
        XCTAssertGreaterThanOrEqual(trade.setting.aperture, 4 - 0.05)
    }

    func testWeatherChangesIncidentEV() {
        XCTAssertEqual(EVEstimator.ambientEV(light: .harshNoon, weather: .clear), 15, accuracy: 0.01)
        XCTAssertEqual(EVEstimator.ambientEV(light: .harshNoon, weather: .rain), 13.3, accuracy: 0.01)
        XCTAssertEqual(EVEstimator.ambientEV(light: .darkSky, weather: .clear), -7.5, accuracy: 0.01)
        XCTAssertEqual(EVEstimator.meterBias(weather: .snow, backlightStops: 1.3), 2.3, accuracy: 0.01)
    }

    private func sampleContext(lensMax: Double) -> ExposureContext {
        ExposureContext(
            lensMaxAperture: lensMax,
            motionLongest: nil,
            stabilityLongest: nil,
            starLongest: nil,
            diffractionAperture: 16,
            creativeAperture: 8,
            wantsDeepDOF: false,
            cleanISO: 3200,
            noisyISO: 12800,
            highlightSensitive: false,
            handheld: true
        )
    }
}
