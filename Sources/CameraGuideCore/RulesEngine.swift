import Foundation

/// Turns a scene plus the photographer's conditions into a full setup.
///
/// Exposure uses incident EV, not a reflected-meter guess:
/// `ISO = 100 × N² / (t × 2^EV)`.
/// Shutter speed is the faster of the reciprocal rule (with crop and a conservative
/// stabilization credit) and a subject-motion floor that scales with focal length.
/// Reflected-meter errors (snow, fog, backlight) become exposure compensation only
/// when the camera is actually metering. In full manual they are already baked in,
/// because exposure compensation does nothing at a fixed ISO on most bodies.
public struct RulesEngine: Sendable {
    public let catalog: SceneCatalog
    public let language: Language

    public init(catalog: SceneCatalog, language: Language = .zhHans) {
        self.catalog = catalog
        self.language = language
    }

    public func recommend(_ request: ShootingRequest) -> Recommendation {
        guard let scene = catalog.scene(id: request.sceneID) else {
            return missingScene(request)
        }
        let variant = scene.variant(id: request.variantID)
        let profile = scene.profile.merged(with: variant?.profile)
        let shot = applyBody(solve(request: request, profile: profile))
        return assemble(scene: scene, variant: variant, shot: shot)
    }

    // MARK: - Solve

    private struct SolveResult {
        var aperture: Double
        var shutter: Double
        var iso: Double
    }

    private struct Shot {
        var request: ShootingRequest
        var profile: SceneProfile
        var focal: Double
        var lensMax: Double
        var crop: Double
        var incidentEV: Double
        var desiredEV: Double
        var backlightApplied: Double
        var meterBias: Double
        var motionLimit: Double?
        var handholdLimit: Double?
        var bindingFloor: Double?
        var starLimit: Double?
        var stabilityLimit: Double?
        var creativeAperture: Double
        var result: SolveResult
        var mode: ShootingMode
        var usesAutoISO: Bool
        var exposureCompensation: Double
        var timer: TimerMode
        var focusMode: FocusMode
        var focusArea: FocusArea
        var subjectDetection: SubjectDetection
        var drive: DriveMode
        var metering: MeteringMode
        var fileFormat: FileFormat
        var wantsDeepDOF: Bool
        var astroLightMismatch: Bool
    }

    private func solve(request original: ShootingRequest, profile: SceneProfile) -> Shot {
        let focal = min(max(original.focalLength, 8), 800)
        let requestedMax = min(max(original.maxAperture, 0.95), 22)
        let lensMax = ExposureGrid.snapAperture(requestedMax, notFasterThan: requestedMax)
        let crop = original.sensor.cropFactor
        let handheld = original.support == .handheld

        let backlightApplied = original.backlight ? max(profile.backlightStops, 0) : 0
        let incident = EVEstimator.ambientEV(light: original.light, weather: original.weather) + profile.exposureBias
        let meterBias = EVEstimator.meterBias(weather: original.weather, backlightStops: backlightApplied)

        let motionLimit = profile.motion.constraint(for: original.motion)?
            .duration(focalLength: focal, crop: crop)
        let handholdLimit: Double? = handheld
            ? ExposureMath.handholdShutter(
                focalLength: focal,
                crop: crop,
                stabilizationStops: original.trustedStabilizationStops
            )
            : nil
        let starLimit = ExposureMath.starShutterLimit(focalLength: focal, crop: crop)
        let vibration = 1 / max(focal * crop, 1)

        var desired = incident - backlightApplied
        var astroMismatch = false
        switch profile.policy {
        case .astro:
            switch original.light {
            case .darkSky:
                desired = incident
            case .night:
                desired = original.weather == .fog ? -4 : -3.5
            default:
                desired = incident
                astroMismatch = true
            }
        case .moon:
            desired = 14
        case .fireworks:
            desired = incident
        default:
            break
        }

        let creative = creativeAperture(profile.aperture, lensMax: lensMax, sensor: original.sensor)
        let mode = shootingMode(profile.policy)
        let autoISO = usesAutoISO(profile.policy, handheld: handheld)
        let binding = [motionLimit, handholdLimit].compactMap { $0 }.min()

        let solved: SolveResult
        switch profile.policy {
        case .action:
            solved = solveWithFloor(
                desiredEV: desired,
                creative: creative,
                lensMax: lensMax,
                floor: binding ?? ExposureGrid.slowestShutter,
                isoOpenThreshold: original.sensor.okISO,
                isoHard: original.sensor.hardISO,
                spendISO: original.motion == .fast ? original.sensor.actionISOBudget : nil
            )
        case .aperturePriority:
            solved = solveWithFloor(
                desiredEV: desired,
                creative: creative,
                lensMax: lensMax,
                floor: binding ?? ExposureGrid.slowestShutter,
                isoOpenThreshold: original.sensor.okISO,
                isoHard: original.sensor.hardISO,
                spendISO: nil
            )
        case .tripodStill:
            if handheld {
                solved = solveWithFloor(
                    desiredEV: desired,
                    creative: creative,
                    lensMax: lensMax,
                    floor: binding ?? ExposureGrid.slowestShutter,
                    isoOpenThreshold: original.sensor.cleanISO,
                    isoHard: original.sensor.hardISO,
                    spendISO: nil
                )
            } else {
                solved = solveTripod(
                    desiredEV: desired,
                    creative: creative,
                    lensMax: lensMax,
                    isoHard: original.sensor.hardISO
                )
            }
        case .astro:
            if handheld {
                let floor = min(handholdLimit ?? starLimit, starLimit)
                solved = solveWithFloor(
                    desiredEV: desired,
                    creative: ExposureGrid.snapAperture(lensMax, notFasterThan: lensMax),
                    lensMax: lensMax,
                    floor: floor,
                    isoOpenThreshold: original.sensor.hardISO,
                    isoHard: original.sensor.hardISO,
                    spendISO: nil
                )
            } else {
                solved = solveAstro(
                    desiredEV: desired,
                    lensMax: lensMax,
                    starLimit: starLimit,
                    isoHard: original.sensor.hardISO
                )
            }
        case .moon:
            var floor = vibration
            if handheld, let handholdLimit {
                floor = min(floor, handholdLimit)
            }
            if let motionLimit {
                floor = min(floor, motionLimit)
            }
            solved = solveMoon(
                lensMax: lensMax,
                floor: floor,
                okISO: original.sensor.okISO,
                isoHard: original.sensor.hardISO
            )
        case .fireworks:
            solved = solveFireworks(lensMax: lensMax, handheld: handheld, handhold: handholdLimit)
        }

        var desiredEV = desired
        if profile.policy == .fireworks {
            desiredEV = ExposureMath.meteredEV(
                aperture: solved.aperture,
                shutter: solved.shutter,
                iso: solved.iso
            )
        }

        let meteringDrivesExposure = autoISO || mode == .aperture || mode == .shutter || mode == .program
        let ec = meteringDrivesExposure ? meterBias : 0

        var timer = profile.timer
        if !handheld && (profile.policy == .tripodStill || profile.policy == .astro || profile.policy == .moon || profile.policy == .fireworks) {
            timer = .seconds2
        }

        var stability: Double?
        if handheld {
            stability = handholdLimit
        } else if profile.policy == .moon {
            stability = vibration
        }

        return Shot(
            request: original,
            profile: profile,
            focal: focal,
            lensMax: lensMax,
            crop: crop,
            incidentEV: incident,
            desiredEV: desiredEV,
            backlightApplied: backlightApplied,
            meterBias: meterBias,
            motionLimit: motionLimit,
            handholdLimit: handholdLimit,
            bindingFloor: binding,
            starLimit: profile.policy == .astro ? starLimit : nil,
            stabilityLimit: stability,
            creativeAperture: creative,
            result: solved,
            mode: mode,
            usesAutoISO: autoISO,
            exposureCompensation: ec,
            timer: timer,
            focusMode: profile.focusMode,
            focusArea: profile.focusArea,
            subjectDetection: profile.subjectDetection,
            drive: profile.drive,
            metering: profile.policy == .fireworks || (profile.policy == .astro && !astroMismatch) ? .manual : profile.metering,
            fileFormat: profile.fileFormat,
            wantsDeepDOF: wantsDeepDOF(profile.aperture),
            astroLightMismatch: astroMismatch
        )
    }

    private func creativeAperture(_ intent: ApertureIntent, lensMax: Double, sensor: SensorFormat) -> Double {
        let raw: Double
        switch intent {
        case .nearWideOpen:
            raw = lensMax * pow(2, 1.0 / 6.0)
        case .shallow(let f), .moderate(let f), .fixed(let f):
            raw = f
        case .deep:
            raw = sensor.deepAperture
        }
        return ExposureGrid.snapAperture(max(raw, lensMax), notFasterThan: lensMax)
    }

    private func wantsDeepDOF(_ intent: ApertureIntent) -> Bool {
        switch intent {
        case .deep:
            return true
        case .moderate(let f):
            return f >= 5.6
        case .fixed(let f):
            return f >= 8
        default:
            return false
        }
    }

    private func shootingMode(_ policy: ExposurePolicy) -> ShootingMode {
        switch policy {
        case .aperturePriority:
            return .aperture
        case .action, .tripodStill, .astro, .fireworks, .moon:
            return .manual
        }
    }

    private func usesAutoISO(_ policy: ExposurePolicy, handheld: Bool) -> Bool {
        switch policy {
        case .action, .aperturePriority:
            return true
        case .tripodStill:
            return handheld
        case .astro, .fireworks, .moon:
            return false
        }
    }

    private func solveWithFloor(
        desiredEV: Double,
        creative: Double,
        lensMax: Double,
        floor: Double,
        isoOpenThreshold: Double,
        isoHard: Double,
        spendISO: Double?
    ) -> SolveResult {
        var aperture = creative
        var shutter = ExposureGrid.snapShutter(notSlowerThan: floor)
        var iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: desiredEV)

        if let spendISO, iso < spendISO {
            var ideal = ExposureMath.shutter(aperture: aperture, iso: spendISO, targetEV: desiredEV)
            if ideal < ExposureGrid.actionShutterCap {
                ideal = ExposureGrid.actionShutterCap
            }
            if ideal + 1e-9 < shutter {
                shutter = ExposureGrid.snapShutter(ideal, notSlowerThan: floor)
                iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: desiredEV)
            }
        }

        if iso < ExposureGrid.baseISO {
            let ideal = ExposureMath.shutter(aperture: aperture, iso: ExposureGrid.baseISO, targetEV: desiredEV)
            if ideal >= ExposureGrid.fastestShutter {
                shutter = ExposureGrid.snapShutter(ideal, notSlowerThan: floor)
                iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: desiredEV)
            } else {
                shutter = ExposureGrid.fastestShutter
                let needed = ExposureMath.aperture(shutter: shutter, iso: ExposureGrid.baseISO, targetEV: desiredEV)
                aperture = ExposureGrid.snapAperture(min(max(needed, lensMax), 22), notFasterThan: lensMax)
                iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: desiredEV)
            }
        }

        if iso > isoOpenThreshold {
            // Open only as far as the ISO threshold requires. A night city does not need f/1.8
            // when f/4 already keeps the ISO inside the clean range.
            let needed = ExposureMath.aperture(shutter: shutter, iso: isoOpenThreshold, targetEV: desiredEV)
            let targetAperture = min(aperture, max(needed, lensMax))
            let opened = ExposureGrid.snapAperture(targetAperture, notFasterThan: lensMax)
            if opened + 0.05 < aperture {
                aperture = opened
                iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: desiredEV)
                if iso < ExposureGrid.baseISO {
                    let ideal = ExposureMath.shutter(aperture: aperture, iso: ExposureGrid.baseISO, targetEV: desiredEV)
                    if ideal >= ExposureGrid.fastestShutter {
                        shutter = ExposureGrid.snapShutter(ideal, notSlowerThan: floor)
                        iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: desiredEV)
                    }
                }
            }
        }

        return SolveResult(
            aperture: aperture,
            shutter: shutter,
            iso: ExposureGrid.snapISO(iso, min: ExposureGrid.baseISO, max: isoHard)
        )
    }

    private func solveTripod(desiredEV: Double, creative: Double, lensMax: Double, isoHard: Double) -> SolveResult {
        var aperture = creative
        var shutter = ExposureMath.shutter(aperture: aperture, iso: ExposureGrid.baseISO, targetEV: desiredEV)
        if shutter < ExposureGrid.fastestShutter {
            shutter = ExposureGrid.fastestShutter
            let needed = ExposureMath.aperture(shutter: shutter, iso: ExposureGrid.baseISO, targetEV: desiredEV)
            aperture = ExposureGrid.snapAperture(min(max(needed, lensMax), 22), notFasterThan: lensMax)
        } else if shutter > ExposureGrid.slowestShutter {
            aperture = ExposureGrid.snapAperture(lensMax, notFasterThan: lensMax)
            shutter = ExposureMath.shutter(aperture: aperture, iso: ExposureGrid.baseISO, targetEV: desiredEV)
            if shutter > ExposureGrid.slowestShutter {
                shutter = ExposureGrid.slowestShutter
            }
        }
        shutter = ExposureGrid.snapShutterNearest(min(max(shutter, ExposureGrid.fastestShutter), ExposureGrid.slowestShutter))
        let iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: desiredEV)
        return SolveResult(
            aperture: aperture,
            shutter: shutter,
            iso: ExposureGrid.snapISO(iso, min: ExposureGrid.baseISO, max: isoHard)
        )
    }

    private func solveAstro(desiredEV: Double, lensMax: Double, starLimit: Double, isoHard: Double) -> SolveResult {
        var aperture = ExposureGrid.snapAperture(lensMax, notFasterThan: lensMax)
        var shutter = ExposureGrid.snapShutter(notSlowerThan: starLimit)
        var iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: desiredEV)
        if lensMax <= 1.4 && iso < 1600 {
            let stopped = ExposureGrid.snapAperture(lensMax * pow(2, 1.0 / 6.0), notFasterThan: lensMax)
            let isoStopped = ExposureMath.iso(aperture: stopped, shutter: shutter, targetEV: desiredEV)
            if isoStopped <= 3200 {
                aperture = stopped
                iso = isoStopped
            }
        }
        if iso < ExposureGrid.baseISO {
            let ideal = ExposureMath.shutter(aperture: aperture, iso: ExposureGrid.baseISO, targetEV: desiredEV)
            shutter = ExposureGrid.snapShutterNearest(min(max(ideal, ExposureGrid.fastestShutter), starLimit))
            iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: desiredEV)
        }
        return SolveResult(
            aperture: aperture,
            shutter: shutter,
            iso: ExposureGrid.snapISO(iso, min: ExposureGrid.baseISO, max: isoHard)
        )
    }

    private func solveMoon(lensMax: Double, floor: Double, okISO: Double, isoHard: Double) -> SolveResult {
        let target = 14.0
        var aperture = ExposureGrid.snapAperture(max(11, lensMax), notFasterThan: lensMax)
        var shutter = ExposureMath.shutter(aperture: aperture, iso: ExposureGrid.baseISO, targetEV: target)
        var iso = ExposureGrid.baseISO
        if shutter > floor {
            shutter = ExposureGrid.snapShutter(notSlowerThan: floor)
            iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: target)
            if iso > okISO {
                let needed = ExposureMath.aperture(shutter: shutter, iso: okISO, targetEV: target)
                aperture = ExposureGrid.snapAperture(max(min(needed, aperture), lensMax), notFasterThan: lensMax)
                iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: target)
            }
        } else {
            shutter = ExposureGrid.snapShutterNearest(max(shutter, ExposureGrid.fastestShutter))
            iso = ExposureMath.iso(aperture: aperture, shutter: shutter, targetEV: target)
        }
        return SolveResult(
            aperture: aperture,
            shutter: shutter,
            iso: ExposureGrid.snapISO(iso, min: ExposureGrid.baseISO, max: isoHard)
        )
    }

    private func solveFireworks(lensMax: Double, handheld: Bool, handhold: Double?) -> SolveResult {
        if handheld {
            let aperture = ExposureGrid.snapAperture(max(2.8, lensMax), notFasterThan: lensMax)
            let limit = min(1.0 / 15, handhold ?? (1.0 / 15))
            let shutter = ExposureGrid.snapShutter(notSlowerThan: limit)
            return SolveResult(aperture: aperture, shutter: shutter, iso: 1600)
        }
        let aperture = ExposureGrid.snapAperture(max(8, lensMax), notFasterThan: lensMax)
        return SolveResult(aperture: aperture, shutter: 4, iso: 100)
    }

    // MARK: - Assemble

    private func applyBody(_ shot: Shot) -> Shot {
        var next = shot
        let base = max(shot.request.baseISO, 50)
        let limited = KitMath.respectMaxShutter(
            aperture: next.result.aperture,
            shutter: next.result.shutter,
            iso: next.result.iso,
            maxShutter: max(shot.request.maxShutter, ExposureGrid.fastestShutter),
            lensMax: shot.lensMax,
            baseISO: 100,
            targetEV: shot.desiredEV
        )
        next.result = SolveResult(aperture: limited.aperture, shutter: limited.shutter, iso: limited.iso)
        let based = KitMath.applyBaseISO(
            aperture: next.result.aperture,
            shutter: next.result.shutter,
            iso: next.result.iso,
            baseISO: base,
            lensMax: shot.lensMax,
            maxShutter: max(shot.request.maxShutter, ExposureGrid.fastestShutter),
            targetEV: shot.desiredEV
        )
        next.result = SolveResult(aperture: based.aperture, shutter: based.shutter, iso: based.iso)
        return next
    }

    private func assemble(scene: ShootingScene, variant: SceneVariant?, shot: Shot) -> Recommendation {
        let achieved = ExposureMath.meteredEV(
            aperture: shot.result.aperture,
            shutter: shot.result.shutter,
            iso: shot.result.iso
        )
        let error = shot.desiredEV - achieved
        let sensor = shot.request.sensor
        let autoMin = shot.usesAutoISO ? max(shot.request.baseISO, 50) : nil
        let autoMax = shot.usesAutoISO ? min(sensor.hardISO, max(sensor.okISO, shot.result.iso)) : nil

        let parameters = [
            modeAdvice(shot),
            apertureAdvice(shot),
            shutterAdvice(shot),
            isoAdvice(shot, autoMax: autoMax),
            compensationAdvice(shot),
            whiteBalanceAdvice(shot),
            focusModeAdvice(shot),
            focusAreaAdvice(shot),
            detectionAdvice(shot),
            driveAdvice(shot),
            meteringAdvice(shot),
            shot.timer == .off ? nil : timerAdvice(shot),
            stabilizationAdvice(shot),
            fileAdvice(shot),
        ].compactMap { $0 }

        let context = ExposureContext(
            lensMaxAperture: shot.lensMax,
            fastestShutter: shot.request.maxShutter,
            minISO: max(shot.request.baseISO, 50),
            motionLongest: shot.motionLimit,
            stabilityLongest: shot.stabilityLimit,
            starLongest: shot.starLimit,
            diffractionAperture: sensor.diffractionAperture,
            creativeAperture: shot.creativeAperture,
            wantsDeepDOF: shot.wantsDeepDOF,
            cleanISO: sensor.cleanISO,
            noisyISO: sensor.okISO,
            highlightSensitive: shot.request.weather == .snow,
            handheld: shot.request.support == .handheld
        )

        var tips = scene.tips.map { $0.resolved(language) }
        if let variant {
            tips.append(contentsOf: variant.tips.map { $0.resolved(language) })
        }
        tips.append(contentsOf: conditionalTips(shot, error: error))

        return Recommendation(
            sceneTitle: scene.name.resolved(language),
            variantTitle: variant?.name.resolved(language),
            mode: shot.mode,
            usesAutoISO: shot.usesAutoISO,
            exposure: ExposureSetting(aperture: shot.result.aperture, shutter: shot.result.shutter, iso: shot.result.iso),
            autoISOMin: autoMin,
            autoISOMax: autoMax,
            exposureCompensation: shot.exposureCompensation,
            targetEV: shot.desiredEV,
            achievedEV: achieved,
            parameters: parameters,
            tips: unique(tips),
            warnings: warnings(shot, error: error),
            context: context,
            summary: summary(shot, error: error).resolve(language),
            bracket: KitMath.bracket(
                sceneID: shot.request.sceneID,
                backlight: shot.request.backlight,
                weather: shot.request.weather,
                mode: shot.mode,
                usesAutoISO: shot.usesAutoISO,
                exposure: ExposureSetting(aperture: shot.result.aperture, shutter: shot.result.shutter, iso: shot.result.iso),
                language: language
            ),
            histogram: KitMath.histogram(
                backlight: shot.request.backlight,
                weather: shot.request.weather,
                light: shot.request.light,
                exposureError: error
            ),
            flash: KitMath.flashAdvice(
                setup: shot.request.flash,
                aperture: shot.result.aperture,
                shutter: shot.result.shutter,
                iso: shot.result.iso,
                syncSpeed: shot.request.syncSpeed,
                language: language
            )
        )
    }

    private func unique(_ lines: [String]) -> [String] {
        var seen: [String] = []
        for line in lines where !line.isEmpty && !seen.contains(line) {
            seen.append(line)
        }
        return seen
    }

    private func text(_ loc: Loc) -> String { loc.resolve(language) }

    // MARK: - Parameter copy

    private func modeAdvice(_ shot: Shot) -> ParameterAdvice {
        let value: Loc
        let reason: Loc
        switch shot.mode {
        case .manual where shot.usesAutoISO:
            value = Loc(zh: "M · 手动 + 自动 ISO", en: "M · Manual + Auto ISO")
            reason = Loc(
                zh: "光圈和快门都按这个场景锁死，ISO 跟着光线走。不用快门优先，是为了不让相机在变暗时擅自收光圈。",
                en: "Aperture and shutter stay locked for the scene; ISO follows the light. Shutter priority is avoided so the body cannot stop the lens down on its own."
            )
        case .manual:
            value = Loc(zh: "M · 手动", en: "M · Manual")
            reason = Loc(
                zh: "光圈、快门、ISO 都按计算值拨。固定 ISO 的 M 档里，曝光补偿通常不起作用。",
                en: "Dial aperture, shutter, and ISO yourself. Exposure compensation usually does nothing in manual with a fixed ISO."
            )
        case .aperture:
            value = Loc(zh: "A · 光圈优先", en: "A · Aperture priority")
            reason = Loc(
                zh: "这张照片先看景深，所以锁光圈。快门是预计值，请看它有没有慢过安全快门；自动 ISO 到顶以后，相机会继续放慢快门。",
                en: "Depth of field comes first, so aperture is locked. The shutter shown is what the meter should choose. Once Auto ISO hits its ceiling the body will slow the shutter further."
            )
        case .shutter:
            value = Loc(zh: "S · 快门优先", en: "S · Shutter priority")
            reason = Loc(
                zh: "快门锁住，光圈浮动。光线一变，景深也会变。",
                en: "Shutter is locked and aperture floats, so depth of field changes with the light."
            )
        case .program:
            value = Loc(zh: "P · 程序自动", en: "P · Program")
            reason = Loc(
                zh: "程序自动不锁定创作参数，这里只在没有更好选择时使用。",
                en: "Program does not lock a creative choice, so it is only used when nothing else fits."
            )
        }
        return advice("mode", .exposure, Loc(zh: "拍摄模式", en: "Mode"), value, reason)
    }

    private func apertureAdvice(_ shot: Shot) -> ParameterAdvice {
        let f = ExposureFormat.aperture(shot.result.aperture)
        let lens = ExposureFormat.aperture(shot.lensMax)
        let creative = ExposureFormat.aperture(shot.creativeAperture)
        let stopsFromCreative = 2 * log2(shot.result.aperture / shot.creativeAperture)
        let reason: Loc
        if shot.profile.policy == .fireworks {
            reason = shot.request.support == .tripod
                ? Loc(zh: "烟花用 \(f) 让光点细一点，也给焦平面留余量。ISO 保持很低，曝光时间去记录光迹。", en: "Fireworks use \(f) so the bursts stay thin and focus has some room. ISO stays low; time records the trail.")
                : Loc(zh: "手持只能开到 \(f) 多接一点光。光迹会很短，脚架才是烟花的正常拍法。", en: "Handheld, \(f) is as much light as this compromise can take. Trails will be short — a tripod is the real fireworks setup.")
        } else if shot.profile.policy == .moon {
            reason = Loc(
                zh: "月亮十一：月面是被太阳照亮的，从 \(creative) 起算。长焦若必须加快快门，再把光圈打开或提高 ISO，而不是按夜景去狂开。",
                en: "Looney 11 starts at \(creative) because the moon's surface is sunlit. If a long lens forces a faster shutter, open up or raise ISO rather than exposing it like a night landscape."
            )
        } else if shot.profile.policy == .astro {
            reason = Loc(
                zh: "星空几乎全开（\(f)）。镜头最大光圈是 \(lens)。只有在 ISO 仍然从容时才收 1/3 档换边角。",
                en: "Astro stays nearly wide open at \(f). The lens opens to \(lens). Stop down a third only when ISO still has room, for cleaner corners."
            )
        } else if stopsFromCreative > 0.4 {
            reason = Loc(
                zh: "创作上想用 \(creative)，但按这个光圈会超过快门上限还过曝，所以收到 \(f)。再收就会碰到衍射。",
                en: "The picture wanted \(creative), but that still overexposed at the fastest shutter, so it is stopped down to \(f)."
            )
        } else if stopsFromCreative < -0.4 {
            reason = Loc(
                zh: "原本倾向 \(creative)，但那样 ISO 会过高，所以打开到 \(f)（镜头最大 \(lens)）。景深会比最初设想更浅。",
                en: "\(creative) pushed ISO too high, so the lens is opened to \(f) (maximum \(lens)). Depth of field will be shallower than the first choice."
            )
        } else {
            switch shot.profile.aperture {
            case .nearWideOpen:
                reason = Loc(
                    zh: "从最大光圈 \(lens) 收到约 1/3 档的 \(f)。长焦和变焦通常在这一档比全开更锐；如果后面 ISO 不够，会再打开。",
                    en: "Stopped about a third from the maximum \(lens), to \(f). Telephotos are usually sharper here than wide open, and the lens opens again if ISO cannot keep up."
                )
            case .deep:
                reason = Loc(
                    zh: "\(shot.request.sensor.deepTitle.resolve(language))风景和建筑用 \(f)，景深和衍射大致相当于全画幅 f/8。不要为了“更清晰”收到 f/16。",
                    en: "On \(shot.request.sensor.deepTitle.resolve(language)), \(f) is the landscape aperture: depth of field and diffraction similar to f/8 on full frame. Stopping to f/16 does not add sharpness."
                )
            case .shallow:
                reason = Loc(
                    zh: "用 \(f) 把主体从背景里剥出来。镜头最大是 \(lens)，再大的光圈这支镜头没有。人多或想要全身都实，再收到 f/4 左右。",
                    en: "\(f) separates the subject. This lens opens to \(lens) and no further. For a group or a full-length figure, stop down toward f/4."
                )
            case .moderate:
                reason = Loc(
                    zh: "用 \(f) 换一层比较深的景深，街拍或环境人像能同时留下背景。光线不够时优先看 ISO，而不是先把光圈收到更小。",
                    en: "\(f) keeps a useful depth of field so the place stays in the picture. When light falls, spend ISO before stopping down further."
                )
            case .fixed:
                reason = Loc(zh: "这个题材把光圈固定在 \(f)。", en: "This scene keeps the aperture at \(f).")
            }
        }
        return advice("aperture", .exposure, Loc(zh: "光圈", en: "Aperture"), Loc(zh: f, en: f), reason)
    }

    private func shutterAdvice(_ shot: Shot) -> ParameterAdvice {
        let shown = ExposureFormat.shutter(shot.result.shutter)
        let equivalent = ExposureFormat.millimeters(shot.focal * shot.crop)
        let reason: Loc
        switch shot.profile.policy {
        case .fireworks:
            reason = shot.request.support == .tripod
                ? Loc(zh: "\(shown) 用来留下烟花的光迹。可以在 2″ 到 8″ 之间试，或用 B 门自己数。对焦先放在无限远。", en: "\(shown) records the trail. Try anything from 2s to 8s, or Bulb. Focus at infinity first.")
                : Loc(zh: "手持只能用 \(shown)，否则机身会抖。这几乎拍不出光迹。", en: "Handheld is limited to \(shown) or the camera shakes. That will not draw a real trail.")
        case .astro:
            let limit = ExposureFormat.shutter(shot.starLimit ?? shot.result.shutter)
            reason = shot.request.support == .tripod
                ? Loc(
                    zh: "快门上限用 400 法则：t ≤ 400 /（\(ExposureFormat.millimeters(shot.focal)) mm × \(ExposureFormat.crop(shot.crop))）≈ \(limit)。比 500 法则更适合高像素机身；更精确可以用 NPF。现在取 \(shown)，让星星尽量还是点。",
                    en: "The 400 rule caps the shutter at 400 / (\(ExposureFormat.millimeters(shot.focal)) mm × \(ExposureFormat.crop(shot.crop))) ≈ \(limit). It is stricter than the 500 rule on dense sensors; NPF is more exact. \(shown) keeps stars as points."
                )
                : Loc(
                    zh: "手持安全快门约 \(shown)，但星星在 \(limit) 之后就会拖线。这两件事没法同时满足，请改用脚架。",
                    en: "The handheld limit is about \(shown), while stars trail after \(limit). Those two constraints cannot both be met. Use a tripod."
                )
        case .moon:
            reason = Loc(
                zh: "月面按日光来曝光，但 \(ExposureFormat.millimeters(shot.focal)) mm（等效 \(equivalent) mm）即使上脚架也不宜慢于倒数法则，否则快门震动和大气抖动会糊。所以快门是 \(shown)，不够的亮度用 ISO 补。",
                en: "The moon is a daylight exposure, but \(ExposureFormat.millimeters(shot.focal)) mm (\(equivalent) mm equivalent) should still respect the reciprocal rule on a tripod because of shutter shock and seeing. Shutter is \(shown); ISO makes up the rest."
            )
        case .tripodStill where shot.request.support == .tripod:
            reason = Loc(
                zh: "脚架上快门可以变长。光圈停在景深合适的一档、ISO 尽量 \(Int(shot.request.baseISO.rounded()))，算出来是 \(shown)。超过 1 秒就用 2 秒延时或快门线。",
                en: "On a tripod the shutter can run long. With the depth-of-field aperture and ISO as close to \(Int(shot.request.baseISO.rounded())) as possible, that is \(shown). Past one second, use a 2-second timer or a release."
            )
        default:
            reason = handheldOrActionShutterReason(shot, shown: shown, equivalent: equivalent)
        }
        let title = shot.mode == .aperture
            ? Loc(zh: "快门（预计）", en: "Shutter (expected)")
            : Loc(zh: "快门", en: "Shutter")
        return advice("shutter", .exposure, title, Loc(zh: shown, en: shown), reason)
    }

    private func handheldOrActionShutterReason(_ shot: Shot, shown: String, equivalent: String) -> Loc {
        let motionText = shot.motionLimit.map { ExposureFormat.shutter($0) }
        let holdText = shot.handholdLimit.map { ExposureFormat.shutter($0) }
        let spedUp = shot.bindingFloor.map { shot.result.shutter < $0 * 0.8 } ?? false
        let holdSentence: String
        let holdSentenceEN: String
        if shot.request.support == .handheld {
            let stops = ExposureFormat.stops(shot.request.trustedStabilizationStops)
            holdSentence = "手持 \(ExposureFormat.millimeters(shot.focal)) mm × 裁切 \(ExposureFormat.crop(shot.crop))，等效 \(equivalent) mm。防抖按 \(stops) 档计算，安全快门约 \(holdText ?? "—")。"
            holdSentenceEN = "Handheld \(ExposureFormat.millimeters(shot.focal)) mm at \(ExposureFormat.crop(shot.crop))× is \(equivalent) mm equivalent. Stabilization is credited a conservative \(stops) stops, not the brochure maximum, so the safe shutter is about \(holdText ?? "—")."
        } else {
            holdSentence = "脚架承担了机身稳定，倒数法则不再限制快门。"
            holdSentenceEN = "The tripod takes care of camera shake, so the reciprocal rule is not the limit."
        }
        let motionSentence: String
        let motionSentenceEN: String
        if let motionText {
            motionSentence = "主体动态要求大约 \(motionText)，并且焦距越长越要快。"
            motionSentenceEN = "Subject motion wants about \(motionText), and a longer lens needs it faster."
        } else {
            motionSentence = "主体按静止处理，没有额外的动态快门。"
            motionSentenceEN = "The subject is treated as still, so there is no extra motion floor."
        }
        let spend: String
        let spendEN: String
        if spedUp {
            if shot.result.iso <= 200 {
                spend = "光线够用，快门可以快于安全下限，ISO 仍留在低位，得到 \(shown)。"
                spendEN = "There is enough light to go faster than the safe minimum and still keep ISO low, so the shutter is \(shown)."
            } else {
                spend = "光线还有余量，所以没有停在最低安全快门，而是加快到 \(shown)，用还能接受的 ISO 换更清晰的瞬间。"
                spendEN = "There is light to spare, so the shutter is pushed to \(shown) instead of sitting on the minimum, spending a still-acceptable ISO on a sharper instant."
            }
        } else {
            spend = "两者取更快的一个，得到 \(shown)。"
            spendEN = "The faster of those limits is \(shown)."
        }
        return Loc(
            zh: "\(holdSentence)\(motionSentence)\(spend)",
            en: "\(holdSentenceEN) \(motionSentenceEN) \(spendEN)"
        )
    }

    private func isoAdvice(_ shot: Shot, autoMax: Double?) -> ParameterAdvice {
        let isoText = ExposureFormat.iso(shot.result.iso)
        let value: Loc
        let reason: Loc
        if shot.usesAutoISO, let autoMax {
            let ceiling = Int(autoMax.rounded())
            value = Loc(
                zh: "自动 100–\(ceiling)（预计 \(Int(shot.result.iso.rounded()))）",
                en: "Auto 100–\(ceiling) (about \(Int(shot.result.iso.rounded())))"
            )
            reason = Loc(
                zh: "预计此刻 \(isoText)。自动 ISO 从 \(Int(shot.request.baseISO.rounded())) 起，上限放到 \(ceiling)，是这块\(shot.request.sensor.shortName.resolve(language))还能用的范围，并给云层或转身进阴影留余量。",
                en: "Expect about \(isoText) right now. Auto ISO starts at \(Int(shot.request.baseISO.rounded())). The ceiling is \(ceiling), which is still usable on \(shot.request.sensor.shortName.resolve(language)) and leaves room for a cloud or a turn into shade."
            )
        } else if shot.result.iso <= 100 {
            value = Loc(zh: isoText, en: isoText)
            reason = Loc(
                zh: "固定 ISO 100，把噪点留到最低，让快门去配合光圈。",
                en: "ISO stays at 100 so noise stays low and the shutter does the adjusting."
            )
        } else {
            value = Loc(zh: isoText, en: isoText)
            reason = Loc(
                zh: "光圈和快门被题材卡住以后，用 \(isoText) 把曝光补到目标。再低就会欠曝或拖影。",
                en: "Aperture and shutter are already spoken for, so \(isoText) is what reaches the target. Any lower and the frame is underexposed or blurred."
            )
        }
        return advice("iso", .exposure, Loc(zh: "感光度", en: "ISO"), value, reason)
    }

    private func compensationAdvice(_ shot: Shot) -> ParameterAdvice {
        let signed = ExposureFormat.signedStops(shot.exposureCompensation)
        let value = Loc(zh: signed, en: signed)
        let reason: Loc
        if shot.usesAutoISO || shot.mode != .manual {
            if abs(shot.exposureCompensation) < 0.05 {
                reason = Loc(
                    zh: "测光面对的反射率接近中灰，补偿保持 0。下面的快门和 ISO 就是测光应有的结果。",
                    en: "The metered subject is close to middle gray, so compensation stays at 0. The shutter and ISO above are what the meter should produce."
                )
            } else {
                reason = Loc(
                    zh: "相机测光会把画面往中灰拉。雪、雾或逆光需要 \(signed) 档。请把补偿拨到这个值：下面的快门和 ISO 已经是补偿之后的预计结果，不要在快门上再加一次。",
                    en: "The meter drags the frame toward middle gray. Snow, fog, or backlight needs \(signed). Dial that in. The shutter and ISO above are already the result after compensation — do not add it a second time on the shutter."
                )
            }
        } else if shot.request.weather == .snow {
            reason = Loc(
                zh: "固定 ISO 的手动档里补偿通常不生效，白雪会按入射光保持白色。如果改成光圈优先或自动 ISO，请设 +1.0，否则测光会把雪拍成灰色。",
                en: "Compensation usually does nothing in manual at a fixed ISO; snow stays white because the exposure follows the incident light. If you switch to aperture priority or Auto ISO, set +1.0 or the meter will turn the snow gray."
            )
        } else if shot.backlightApplied > 0 {
            reason = Loc(
                zh: "逆光多给的 \(ExposureFormat.stops(shot.backlightApplied)) 档已经算进快门和 ISO。固定手动时不用再拨补偿。",
                en: "The extra \(ExposureFormat.stops(shot.backlightApplied)) stops for backlight are already in the shutter and ISO. Leave compensation alone in fixed manual."
            )
        } else {
            reason = Loc(
                zh: "固定手动曝光，补偿保持 0。",
                en: "Fixed manual exposure, so compensation stays at 0."
            )
        }
        return advice("exposureCompensation", .exposure, Loc(zh: "曝光补偿", en: "Exposure comp."), value, reason)
    }

    private func whiteBalanceAdvice(_ shot: Shot) -> ParameterAdvice {
        let resolved = resolveWhiteBalance(shot)
        return advice("whiteBalance", .exposure, Loc(zh: "白平衡", en: "White balance"), resolved.0, resolved.1)
    }

    private func resolveWhiteBalance(_ shot: Shot) -> (Loc, Loc) {
        let daylight = Loc(zh: "日光 5200K", en: "Daylight 5200K")
        let cloudy = Loc(zh: "阴天 6000K", en: "Cloudy 6000K")
        let auto = Loc(zh: "自动", en: "Auto")
        switch shot.profile.whiteBalance {
        case .daylight:
            return (daylight, Loc(zh: "这个题材要固定的日光色温，避免自动白平衡在每一张之间漂移。RAW 里仍可再调。", en: "This scene wants a fixed daylight balance so Auto WB does not drift frame to frame. RAW can still be edited."))
        case .tungstenOrAuto:
            return (
                Loc(zh: "自动，或 3200–4000K", en: "Auto, or 3200–4000K"),
                Loc(zh: "室内光源经常是钨丝灯、LED 混在一起。先用自动，若整场都是暖黄灯再固定到 3200–4000K。务必拍 RAW。", en: "Indoor light is often tungsten mixed with LED. Start on Auto; lock 3200–4000K only when the whole room is warm tungsten. Shoot RAW.")
            )
        case .autoMixed:
            return (auto, Loc(zh: "光源不单一，自动白平衡更省事。颜色是否准确交给 RAW，不要在机内为了小屏幕反复改。", en: "The light is mixed, so Auto WB is the practical choice. Settle the color in RAW instead of chasing the rear screen."))
        case .preserveSceneColor:
            if shot.request.weather == .fog || shot.request.light == .overcast || (shot.request.weather == .cloudy && shot.request.light.isDaylight) {
                return (cloudy, Loc(zh: "阴天或雾的光谱偏冷，阴天白平衡让肤色和石头不发青。", en: "Overcast and fog are cool. Cloudy WB keeps skin and stone from going cyan."))
            }
            if shot.request.weather == .snow && shot.request.light.isDaylight {
                return (daylight, Loc(zh: "雪地用日光。阴影里的雪容易偏蓝，若整张都在阴影里，再改阴天或加 200K。", en: "Snow in sun wants daylight. Snow in shade goes blue; switch to Cloudy or add 200K when the whole frame is in shade."))
            }
            switch shot.request.light {
            case .goldenHour:
                return (daylight, Loc(zh: "黄金时刻用日光，把暖调留下来。自动白平衡会把它拉回中性，金色就没了。", en: "Golden hour wants daylight so the warmth stays. Auto WB pulls it back to neutral and the gold disappears."))
            case .blueHour:
                return (daylight, Loc(zh: "蓝调用日光，蓝色才会留下。自动白平衡会把蓝调抵消掉。", en: "Blue hour wants daylight so the blue remains. Auto WB will neutralize it."))
            case .night, .indoorBright, .indoorDim:
                return (auto, Loc(zh: "夜晚和室内光源混杂，先用自动。RAW 可以事后统一。", en: "Night and indoor light is mixed, so start on Auto. RAW can be matched later."))
            case .darkSky:
                return (daylight, Loc(zh: "星空从日光 5200K 起步，天空不会被偏暖的灯火预设染黄。若想压光害，可试 4000K，仍以 RAW 为准。", en: "Start the night sky at daylight 5200K so it is not stained by a tungsten preset. Try 4000K to tame light pollution, and finish it in RAW."))
            default:
                return (daylight, Loc(zh: "日光下用日光白平衡，颜色最接近眼睛看到的样子。", en: "Daylight WB in daylight is the closest match to what the eye sees."))
            }
        }
    }

    private func focusModeAdvice(_ shot: Shot) -> ParameterAdvice {
        let value: Loc
        let reason: Loc
        switch shot.focusMode {
        case .afC:
            value = Loc(zh: "AF-C · 连续对焦", en: "AF-C · Continuous")
            switch shot.subjectDetection {
            case .humanEye:
                reason = Loc(
                    zh: "连续对焦。佳能称为 Servo，尼康和索尼也是 AF-C。人会呼吸和晃，眼部对焦配合 AF-C 比单次更稳。",
                    en: "Continuous AF. Canon calls it Servo; Nikon and Sony call it AF-C. People breathe and sway, so eye AF plus AF-C is steadier than single-shot."
                )
            case .animal, .animalEye:
                reason = Loc(
                    zh: "连续对焦。佳能称为 Servo，尼康和索尼也是 AF-C。鸟和动物不会停住等你对焦，半按或背键要一直跟。",
                    en: "Continuous AF. Canon calls it Servo; Nikon and Sony call it AF-C. Birds and animals will not hold still, so keep tracking with a half-press or back button."
                )
            case .off:
                reason = Loc(
                    zh: "连续对焦，主体一动就修正。佳能称为 Servo，尼康和索尼也是 AF-C。",
                    en: "Continuous AF keeps correcting as the subject moves. Canon calls it Servo; Nikon and Sony call it AF-C."
                )
            }
        case .afS:
            value = Loc(zh: "AF-S · 单次对焦", en: "AF-S · Single")
            reason = Loc(
                zh: "半按锁定焦点，适合不再移动的主体。重新构图前先确认焦点没有落在背景上。",
                en: "Half-press locks focus. Right for a subject that will not move. Check that focus did not fall on the background before you recompose."
            )
        case .manual:
            value = Loc(zh: "MF · 手动对焦", en: "MF · Manual")
            reason = Loc(
                zh: "自动对焦在这种对比下会拉风箱。放大实时取景，对在眼睛、月面或一颗亮星上，再关掉自动对焦以免快门前被改掉。",
                en: "Autofocus will hunt in this contrast. Magnify live view, focus on the eye, the lunar surface, or a bright star, then leave AF off so the shutter press cannot change it."
            )
        }
        return advice("focusMode", .focus, Loc(zh: "对焦模式", en: "Focus mode"), value, reason)
    }

    private func focusAreaAdvice(_ shot: Shot) -> ParameterAdvice {
        let value: Loc
        let reason: Loc
        switch shot.focusArea {
        case .single:
            value = Loc(zh: "单点", en: "Single point")
            reason = Loc(zh: "单点落在你要实的那一个位置上，例如眼睛或菜的前缘，避免区域对焦自己去找对比更高的背景。", en: "Put a single point on the thing that must be sharp — an eye, or the near edge of the plate — so a zone does not jump to a higher-contrast background.")
        case .zone:
            value = Loc(zh: "区域", en: "Zone")
            reason = Loc(zh: "区域比单点宽容，鸟或人在框里移动时不容易丢。区域不要大到把背景的树枝也包进来。", en: "A zone is more forgiving than one point when a bird or a person drifts. Keep it small enough that branches behind them stay out of it.")
        case .wide:
            value = Loc(zh: "宽区域", en: "Wide")
            reason = Loc(zh: "飞鸟和快速运动用宽区域，让主体识别在整个画面里接手。背景很乱时再缩小到区域。", en: "Birds in flight and fast sport want a wide area so subject detection can take over the frame. Shrink it to a zone when the background is busy.")
        case .center:
            value = Loc(zh: "中心", en: "Center")
            reason = Loc(zh: "中心点对比最可靠。对实以后如果要重新构图，记住景深是否还盖得住主体。", en: "The center point is the most reliable. If you recompose after focusing, make sure depth of field still covers the subject.")
        }
        return advice("focusArea", .focus, Loc(zh: "对焦区域", en: "Focus area"), value, reason)
    }

    private func detectionAdvice(_ shot: Shot) -> ParameterAdvice {
        let value: Loc
        let reason: Loc
        switch shot.subjectDetection {
        case .off:
            value = Loc(zh: "关闭", en: "Off")
            reason = Loc(zh: "这个画面没有需要追踪的眼睛。关掉主体识别，免得远处的路人或鸟把焦点抢走。", en: "Nothing here needs an eye track. Turn subject detection off so a distant person or bird cannot steal focus.")
        case .humanEye:
            value = Loc(zh: "人眼", en: "Human eye")
            reason = Loc(zh: "眼部对焦放在靠近镜头的那只眼睛上。戴眼镜或侧脸识别失败时，退回单点对焦到眼睛。", en: "Eye AF belongs on the eye closer to the camera. If glasses or a profile make it miss, drop back to a single point on the eye.")
        case .animal:
            value = Loc(zh: "动物", en: "Animal")
            reason = Loc(zh: "打开动物识别，优先身体轮廓。能稳定识别眼睛时再切到动物眼。", en: "Animal detection tracks the body. Switch to animal-eye when the eye stays reliably detected.")
        case .animalEye:
            value = Loc(zh: "动物眼", en: "Animal eye")
            reason = Loc(zh: "对在眼睛上，羽毛和毛发才有附着点。识别跳到背景时，暂时缩小对焦区域帮它找回。", en: "The eye is what makes feathers and fur feel sharp. If detection jumps to the background, shrink the focus area until it locks again.")
        }
        return advice("subjectDetection", .focus, Loc(zh: "主体识别", en: "Subject detect"), value, reason)
    }

    private func driveAdvice(_ shot: Shot) -> ParameterAdvice {
        let value: Loc
        let reason: Loc
        switch shot.drive {
        case .single:
            value = Loc(zh: "单张", en: "Single")
            reason = Loc(zh: "单张就够。连拍会灌满卡，也会让你在不需要的时候失去节奏。", en: "One frame is enough. A burst only fills the card and breaks your timing.")
        case .lowBurst:
            value = Loc(zh: "低速连拍", en: "Low burst")
            reason = Loc(zh: "低速连拍留住一个表情或一次抬头，又不会像高速连拍那样无法筛选。仪式上优先静音快门。", en: "A short burst keeps one expression or one glance without the uneditable pile a high-speed burst creates. At a ceremony, prefer the silent shutter.")
        case .highBurst:
            value = Loc(zh: "高速连拍", en: "High burst")
            reason = Loc(zh: "高速连拍，并且如果机身有“对焦优先”就用它。飞鸟的翅膀和球的位置只存在于其中一两帧。", en: "High-speed burst, and focus-priority if the body offers it. A wing or a ball only sits in one or two of those frames.")
        }
        return advice("drive", .capture, Loc(zh: "驱动模式", en: "Drive"), value, reason)
    }

    private func meteringAdvice(_ shot: Shot) -> ParameterAdvice {
        let value: Loc
        let reason: Loc
        switch shot.metering {
        case .evaluative:
            value = Loc(zh: "评价测光", en: "Evaluative")
            reason = shot.exposureCompensation == 0
                ? Loc(zh: "评价测光配合面部或主体识别就够。看直方图，不要看屏幕亮度。", en: "Evaluative metering plus face or subject detection is enough. Trust the histogram, not the screen brightness.")
                : Loc(zh: "仍用评价测光，但一定加上前面的曝光补偿。点测光只在你能稳定点到主体时才更准。", en: "Stay on evaluative metering, and do apply the compensation above. Spot is more accurate only when you can keep it on the subject.")
        case .centerWeighted:
            value = Loc(zh: "中央重点", en: "Center-weighted")
            reason = Loc(zh: "中央重点忽略边缘的大亮大暗，适合主体稳定地待在中间。", en: "Center-weighted ignores a very bright or dark edge. It fits a subject that stays in the middle.")
        case .spot:
            value = Loc(zh: "点测光", en: "Spot")
            reason = Loc(zh: "点测光对在要保留细节的那一块上，例如月面或逆光的脸。测完如果重新构图，曝光会变，最好用曝光锁定。", en: "Spot the area whose detail you must keep, such as the moon or a backlit face. Recomposing changes the reading, so use exposure lock.")
        case .highlightWeighted:
            value = Loc(zh: "高光加权", en: "Highlight-weighted")
            reason = Loc(zh: "高光加权先保住白雪、婚纱和灯。暗部宁可欠一点，也不要让高光死白。", en: "Highlight-weighted saves snow, a white dress, and lamps. Let the shadows go a little dark rather than clipping the highlights.")
        case .manual:
            value = Loc(zh: "手动，测光仅作参考", en: "Manual, meter is a hint")
            reason = Loc(zh: "这种光线下测光表不可靠。按给出的三档曝光拍，再用直方图改，不要跟着测光表走。", en: "The meter is not trustworthy in this light. Use the three exposure settings given here, then correct from the histogram.")
        }
        return advice("metering", .capture, Loc(zh: "测光", en: "Metering"), value, reason)
    }

    private func timerAdvice(_ shot: Shot) -> ParameterAdvice {
        let value: Loc
        let reason: Loc
        switch shot.timer {
        case .off:
            value = Loc(zh: "关闭", en: "Off")
            reason = Loc(zh: "不需要延时。", en: "No timer.")
        case .seconds2:
            value = Loc(zh: "2 秒", en: "2 seconds")
            reason = Loc(zh: "2 秒延时让按下快门的震动过去。比 10 秒更不容易错过光线，也比手直接按更稳。有快门线可以不用延时。", en: "Two seconds lets the press die out. It is less likely to miss the light than ten seconds, and steadier than your finger. A release replaces it.")
        case .seconds5:
            value = Loc(zh: "5 秒", en: "5 seconds")
            reason = Loc(zh: "5 秒足够走到画面里，或让脚架完全静下来。", en: "Five seconds is enough to step into the frame or to let the tripod go still.")
        }
        return advice("timer", .capture, Loc(zh: "延时", en: "Self-timer"), value, reason)
    }

    private func stabilizationAdvice(_ shot: Shot) -> ParameterAdvice {
        let value: Loc
        let reason: Loc
        if shot.request.support == .tripod {
            value = Loc(zh: "关闭", en: "Off")
            reason = Loc(
                zh: "上了脚架就关掉机身防抖和镜头防抖。防抖元件在没有抖动时会自己慢慢漂，长曝光反而糊。跟着摇拍的镜头防抖模式也不要留在正常模式。",
                en: "On a tripod, turn body and lens stabilization off. With nothing to correct, the element drifts and blurs a long exposure. Leave panning modes off too."
            )
        } else if shot.request.stabilization == .off {
            value = Loc(zh: "未配备，保持关闭", en: "None, leave off")
            reason = Loc(
                zh: "没有防抖可用，安全快门就是完整的倒数法则。想再慢就靠脚架或把肘支住。",
                en: "There is no stabilization to turn on, so the safe shutter is the full reciprocal rule. Anything slower needs a tripod or a braced elbow."
            )
        } else {
            let name: Loc
            switch shot.request.stabilization {
            case .off:
                name = Loc(zh: "防抖", en: "stabilization")
            case .optical:
                name = Loc(zh: "镜头防抖", en: "lens stabilization")
            case .ibis:
                name = Loc(zh: "机身防抖", en: "IBIS")
            case .both:
                name = Loc(zh: "机身 + 镜头防抖", en: "IBIS + lens stabilization")
            }
            value = Loc(zh: "开启\(name.zh)", en: "\(name.en) on")
            let stops = ExposureFormat.stops(shot.request.trustedStabilizationStops)
            reason = Loc(
                zh: "手持请打开\(name.zh)。快门只信任了 \(stops) 档，而不是说明书上的 7 档或 8 档；剩下的余量用来对付呼吸和快门震动。横向追随可改用镜头的模式 2。",
                en: "Handheld, turn \(name.en) on. The shutter only trusts \(stops) stops, not a 7- or 8-stop brochure claim; the rest covers breathing and shutter shock. For a pan, use the lens's mode 2."
            )
        }
        return advice("stabilization", .body, Loc(zh: "防抖", en: "Stabilization"), value, reason)
    }

    private func fileAdvice(_ shot: Shot) -> ParameterAdvice {
        switch shot.fileFormat {
        case .raw:
            return advice(
                "fileFormat",
                .file,
                Loc(zh: "文件格式", en: "File format"),
                Loc(zh: "RAW（无损压缩）", en: "RAW (lossless)"),
                Loc(zh: "白平衡和轻微曝光都能后期改。无损压缩 RAW 不牺牲画质，也比未压缩省卡。14 bit 更适合风景的大光比。", en: "White balance and a small exposure miss can be fixed later. Lossless RAW keeps the quality and saves space versus uncompressed. 14-bit is worth it for high-contrast landscapes.")
            )
        case .rawPlusJPEG:
            return advice(
                "fileFormat",
                .file,
                Loc(zh: "文件格式", en: "File format"),
                Loc(zh: "RAW + JPEG", en: "RAW + JPEG"),
                Loc(zh: "当天可能要交片，JPEG 能直接选；RAW 留下白纱和混合光源的后期余地。", en: "You may have to deliver today, so JPEG can be picked at once. RAW keeps room for a white dress and mixed light.")
            )
        }
    }

    private func advice(_ id: String, _ group: ParameterGroup, _ title: Loc, _ value: Loc, _ reason: Loc) -> ParameterAdvice {
        ParameterAdvice(id: id, group: group, title: text(title), value: text(value), reason: text(reason))
    }

    // MARK: - Tips and warnings

    private func conditionalTips(_ shot: Shot, error: Double) -> [String] {
        var lines: [Loc] = []
        if error > 0.45 {
            lines.append(Loc(
                zh: "按相机做得到的最快快门和最小光圈，仍然大约亮 \(ExposureFormat.stops(error)) 档。加同档数的 ND，或等到光弱下来。",
                en: "At the fastest shutter and smallest useful aperture the frame is still about \(ExposureFormat.stops(error)) stops hot. Add that much ND, or wait for the light to drop."
            ))
        }
        if error < -0.45 {
            lines.append(Loc(
                zh: "已经开到镜头最大、ISO 也到了上限，仍大约暗 \(ExposureFormat.stops(-error)) 档。再放慢快门就会糊。接受欠曝，或换更快的镜头。",
                en: "The lens is wide open and ISO is at its ceiling, and the frame is still about \(ExposureFormat.stops(-error)) stops dark. A slower shutter will blur. Accept the underexposure or use a faster lens."
            ))
        }
        if shot.result.iso > shot.request.sensor.cleanISO {
            lines.append(Loc(
                zh: "ISO 高于这块传感器的干净区间。对焦点要准，后期只做轻度降噪，不要把羽毛和皮肤磨平。",
                en: "ISO is above the clean range for this sensor. Focus has to be exact. Denoise lightly so feathers and skin are not smeared."
            ))
        }
        if shot.request.weather == .snow {
            lines.append(Loc(zh: "雪是高反射。手动按现在这组即可；一旦交给测光，补偿 +1.0，否则白雪变灰。", en: "Snow is highly reflective. These manual settings are already right; if the meter is driving exposure, set +1.0 or the snow goes gray."))
        }
        if shot.request.weather == .fog {
            lines.append(Loc(zh: "雾会骗测光，也会吃掉对比。自动曝光可再加 +0.3 到 +0.7，让雾发亮而不是一块灰。", en: "Fog fools the meter and flattens contrast. In an auto mode, add +0.3 to +0.7 so the fog stays luminous instead of gray."))
        }
        if shot.backlightApplied >= 0.7 {
            lines.append(Loc(
                zh: "这组曝光是为了保住主体。如果想要剪影，按环境光来，并再减 0.7 到 1 档。",
                en: "This exposure saves the subject. For a silhouette, expose for the background and take another 0.7 to 1 stop away."
            ))
        }
        if shot.request.backlight && shot.profile.backlightStops == 0 {
            lines.append(Loc(zh: "这个题材不按逆光去加曝光。逆光在这里是光本身，而不是需要补亮的脸。", en: "This scene does not add exposure for backlight. Here the backlight is the picture, not a face that needs saving."))
        }
        if shot.request.support == .tripod && shot.request.stabilization != .off {
            lines.append(Loc(zh: "记得真正把防抖拨到关闭。只在参数表上写“关闭”而机身仍开着，长曝光还是会糊。", en: "Actually switch stabilization off. Leaving it on while the notes say off still blurs a long exposure."))
        }
        if shot.profile.policy == .astro && shot.request.support == .handheld {
            lines.append(Loc(zh: "星空请用脚架，并关闭防抖和长时间曝光降噪（降噪会让你错过下一张）。", en: "Use a tripod for the sky, and turn stabilization and long-exposure noise reduction off. Noise reduction makes you miss the next frame."))
        } else if shot.profile.policy == .astro {
            lines.append(Loc(zh: "若要后期堆栈，关掉长时间曝光降噪和高 ISO 降噪。对焦放大一颗亮星，宁肯略微欠一点也不要让天空死白。", en: "If you will stack, turn long-exposure and high-ISO noise reduction off. Magnify a bright star. Slightly dark is better than a blown sky."))
        }
        if shot.astroLightMismatch {
            lines.append(Loc(zh: "当前光线不是暗夜或城市夜空，星空参数会退回到这档光的正常曝光。要拍银河，请把光线改成「暗夜」。", en: "This is not dark-sky or night light, so the astro recipe falls back to a normal exposure. For the Milky Way, set the light to dark sky."))
        }
        if shot.request.weather == .rain {
            lines.append(Loc(zh: "雨会打湿镜头前组。遮光罩、布和一只塑料袋比再开一档光圈有用。反差低，后期再加对比。", en: "Rain hits the front element. A hood, a cloth, and a plastic bag matter more than another stop of aperture. Contrast is low; add it later."))
        }
        if shot.profile.policy == .tripodStill && shot.request.support == .tripod {
            lines.append(Loc(zh: "对焦大约放在画面纵深的前三分之一，或用超焦距。光圈已经考虑衍射，不必再收。", en: "Focus about a third of the way into the scene, or at the hyperfocal distance. Diffraction is already in the aperture choice; do not stop down further."))
        }
        if (shot.request.sceneID == "birds" || shot.request.sceneID == "sports") && shot.request.motion == .fast {
            lines.append(Loc(zh: "如果想表现速度，可以改成横向追随：快门放慢到 1/60–1/125，镜头防抖用模式 2，主体跟着走，背景拉成线条。", en: "To show speed, pan instead: 1/60–1/125, lens stabilization in mode 2, follow the subject, and let the background streak."))
        }
        if shot.request.sceneID == "wedding" {
            lines.append(Loc(zh: "白纱和白衬衫可以再加 +0.3 到 +0.7，否则衣服发灰。仪式上用静音快门，不挡视线，也不要直闪。", en: "A white dress or shirt can take another +0.3 to +0.7 or the cloth goes gray. At the ceremony use the silent shutter, stay out of sightlines, and skip direct flash."))
        }
        if shot.profile.policy == .moon {
            lines.append(Loc(zh: "这组只照顾月面。想同时留下地面的月夜，需要包围曝光或后期合成，一张直出做不到。", en: "This exposure is only for the moon's surface. A moonlit landscape in the same frame needs a bracket or a composite; one straight frame cannot do both."))
        }
        if shot.profile.policy == .fireworks && shot.request.support == .handheld {
            lines.append(Loc(zh: "手持烟花只是权宜。脚架、ISO 100、f/8、数秒曝光才是能看的光迹。", en: "Handheld fireworks are a compromise. A tripod, ISO 100, f/8, and a few seconds is the exposure that actually draws the burst."))
        }
        if shot.result.aperture > shot.request.sensor.diffractionAperture + 0.3 {
            lines.append(Loc(zh: "光圈已经进入衍射。除非必须再换景深，否则不要继续收。", en: "The aperture is into diffraction. Do not stop down further unless you truly need the depth of field."))
        }
        return lines.map { $0.resolve(language) }
    }

    private func warnings(_ shot: Shot, error: Double) -> [PhotoWarning] {
        var notes: [PhotoWarning] = []
        if error > 0.45 {
            notes.append(PhotoWarning(
                id: "over",
                severity: .serious,
                message: text(Loc(
                    zh: "最快快门和可用的最小光圈仍然大约过曝 \(ExposureFormat.stops(error)) 档，需要 ND。",
                    en: "Even the fastest shutter and the smallest useful aperture are about \(ExposureFormat.stops(error)) stops over. You need an ND filter."
                ))
            ))
        }
        if error < -0.45 {
            notes.append(PhotoWarning(
                id: "under",
                severity: .serious,
                message: text(Loc(
                    zh: "按可接受的最高 ISO 仍然大约欠曝 \(ExposureFormat.stops(-error)) 档。",
                    en: "Even at the highest acceptable ISO the frame is about \(ExposureFormat.stops(-error)) stops under."
                ))
            ))
        }
        if shot.profile.policy == .astro && shot.request.support == .handheld {
            notes.append(PhotoWarning(
                id: "astroHandheld",
                severity: .serious,
                message: text(Loc(
                    zh: "手持拍不到点状星空。下面的快门要么拖线，要么严重欠曝。",
                    en: "Point stars are not a handheld picture. The shutter below will either trail or badly underexpose."
                ))
            ))
        }
        if shot.profile.policy == .fireworks && shot.request.support == .handheld {
            notes.append(PhotoWarning(
                id: "fireworksHandheld",
                severity: .caution,
                message: text(Loc(zh: "手持烟花几乎没有光迹，强烈建议脚架。", en: "Handheld fireworks barely leave a trail. A tripod is the setup that works."))
            ))
        }
        if shot.result.iso > shot.request.sensor.okISO + 1 {
            notes.append(PhotoWarning(
                id: "noise",
                severity: .caution,
                message: text(Loc(
                    zh: "预计 ISO \(Int(shot.result.iso.rounded())) 已高于这块传感器比较稳妥的上限。",
                    en: "The expected ISO \(Int(shot.result.iso.rounded())) is above a practical ceiling for this sensor."
                ))
            ))
        }
        return notes
    }

    private func summary(_ shot: Shot, error: Double) -> Loc {
        if shot.profile.policy == .fireworks {
            return Loc(
                zh: "烟花是点光源，不按环境 EV 计算。用低感、较小光圈和数秒曝光记录光迹。",
                en: "Fireworks are point sources, so this is not an ambient-EV exposure. Low ISO, a smaller aperture, and a few seconds record the trail."
            )
        }
        if shot.profile.policy == .moon {
            return Loc(
                zh: "月面按月亮十一，目标约 EV 14，而不是夜景的 EV \(ExposureFormat.ev(shot.incidentEV))。等效焦距 \(ExposureFormat.millimeters(shot.focal * shot.crop)) mm。",
                en: "The moon uses Looney 11, about EV 14, not the night-landscape EV \(ExposureFormat.ev(shot.incidentEV)). Equivalent focal length \(ExposureFormat.millimeters(shot.focal * shot.crop)) mm."
            )
        }
        let backlight = shot.backlightApplied > 0
            ? "逆光已多给 \(ExposureFormat.stops(shot.backlightApplied)) 档。"
            : "没有额外的逆光补偿。"
        let backlightEN = shot.backlightApplied > 0
            ? "Backlight adds \(ExposureFormat.stops(shot.backlightApplied)) stops."
            : "No extra backlight compensation."
        let rounding = abs(error) > 0.3
            ? "取整到相机档位后，和理论值差 \(ExposureFormat.signedStops(error)) 档。"
            : ""
        let roundingEN = abs(error) > 0.3
            ? " Rounded to camera steps, the result is \(ExposureFormat.signedStops(error)) stops from the ideal."
            : ""
        return Loc(
            zh: "入射光约 EV \(ExposureFormat.ev(shot.incidentEV))，目标曝光 EV \(ExposureFormat.ev(shot.desiredEV))。\(backlight)\(rounding)",
            en: "Incident light is about EV \(ExposureFormat.ev(shot.incidentEV)); the target exposure is EV \(ExposureFormat.ev(shot.desiredEV)). \(backlightEN)\(roundingEN)"
        )
    }

    private func missingScene(_ request: ShootingRequest) -> Recommendation {
        let exposure = ExposureSetting(aperture: 4, shutter: 1.0 / 125, iso: 100)
        let message = text(Loc(zh: "没有找到这个场景。", en: "This scene is not in the catalog."))
        return Recommendation(
            sceneTitle: message,
            variantTitle: nil,
            mode: .manual,
            usesAutoISO: false,
            exposure: exposure,
            autoISOMin: nil,
            autoISOMax: nil,
            exposureCompensation: 0,
            targetEV: ExposureMath.meteredEV(exposure),
            achievedEV: ExposureMath.meteredEV(exposure),
            parameters: [],
            tips: [],
            warnings: [PhotoWarning(id: "missing", severity: .serious, message: message)],
            context: ExposureContext(
                lensMaxAperture: 4,
                diffractionAperture: 16,
                creativeAperture: 4,
                wantsDeepDOF: false,
                cleanISO: 3200,
                noisyISO: 12800,
                highlightSensitive: false,
                handheld: true
            ),
            summary: message
        )
    }
}

private extension SensorFormat {
    var shortName: Loc {
        switch self {
        case .fullFrame: return Loc(zh: "全画幅", en: "full-frame sensor")
        case .apsc: return Loc(zh: "APS-C", en: "APS-C sensor")
        case .m43: return Loc(zh: "M4/3", en: "Micro Four Thirds sensor")
        }
    }

    var deepTitle: Loc {
        switch self {
        case .fullFrame: return Loc(zh: "全画幅", en: "full frame")
        case .apsc: return Loc(zh: "APS-C", en: "APS-C")
        case .m43: return Loc(zh: "M4/3", en: "Micro Four Thirds")
        }
    }
}
