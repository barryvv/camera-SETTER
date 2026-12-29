import CameraGuideCore
import SwiftUI

struct RecommendationView: View {
    @Environment(GuideStore.self) private var store
    let request: ShootingRequest
    @State private var draft: ExposureSetting?
    @State private var keepExposure = true
    @State private var compensate: ExposureParameter = .shutter
    @State private var didSaveFavorite = false

    private var recommendation: Recommendation {
        RulesEngine(catalog: store.catalog, language: store.language).recommend(request)
    }

    var body: some View {
        let recommendation = recommendation
        let current = draft ?? recommendation.exposure
        let trade = ExposureAdjuster.analyze(
            baseline: recommendation.exposure,
            current: current,
            context: recommendation.context,
            language: store.language
        )
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header(recommendation)
                MeterPanel(
                    mode: recommendation.mode.letter,
                    aperture: ExposureFormat.aperture(current.aperture),
                    shutter: ExposureFormat.shutter(current.shutter),
                    iso: isoReadout(current, recommendation: recommendation),
                    ev: ExposureFormat.ev(recommendation.targetEV),
                    compensation: ExposureFormat.signedStops(recommendation.exposureCompensation),
                    autoISO: autoCaption(recommendation)
                )
                Text(recommendation.summary)
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if !recommendation.warnings.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(recommendation.warnings) { warning in
                            WarningCard(warning: warning)
                        }
                    }
                }
                histogram(recommendation)
                if let bracket = recommendation.bracket {
                    bracketCard(bracket)
                }
                if let flash = recommendation.flash {
                    ReasonRow(
                        title: store.text(UICopy.flash),
                        value: flash.needsHighSpeedSync
                            ? store.text(UICopy.highSpeedSync)
                            : ExposureFormat.aperture(flash.fullPowerAperture),
                        reason: flash.summary
                    )
                }
                Button(store.text(didSaveFavorite ? UICopy.favoriteSaved : UICopy.saveFavorite)) {
                    let name = recommendation.variantTitle.map { "\(recommendation.sceneTitle) · \($0)" } ?? recommendation.sceneTitle
                    store.saveFavorite(name: name, request: request)
                    didSaveFavorite = true
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(Theme.amber)
                parameterList(recommendation)
                if !recommendation.tips.isEmpty {
                    tips(recommendation.tips)
                }
                adjustSection(recommendation: recommendation, current: current, trade: trade)
                Text(store.text(UICopy.disclaimer))
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(recommendation.sceneTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func histogram(_ recommendation: Recommendation) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.text(UICopy.histogram))
                .font(.headline)
                .foregroundStyle(Theme.ink)
            GeometryReader { proxy in
                let count = max(recommendation.histogram.count, 1)
                let spacing: CGFloat = 2
                let barWidth = max(CGFloat(2), (proxy.size.width - spacing * CGFloat(count - 1)) / CGFloat(count))
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(Array(recommendation.histogram.enumerated()), id: \.offset) { _, value in
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Theme.amber.opacity(0.85))
                            .frame(width: barWidth, height: max(CGFloat(4), 72 * CGFloat(value)))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: 76)
            Text(store.text(UICopy.histogramNote))
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }

    private func bracketCard(_ bracket: BracketPlan) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(store.text(UICopy.bracket))
                .font(.headline)
                .foregroundStyle(Theme.ink)
            Text(bracket.values.joined(separator: "   "))
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .foregroundStyle(Theme.amber)
            Text(bracket.reason)
                .font(.footnote)
                .foregroundStyle(Theme.muted)
        }
    }

    private func header(_ recommendation: Recommendation) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let variant = recommendation.variantTitle {
                Text(variant)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.amber)
            }
            Text(store.text(UICopy.why))
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.ink)
        }
        .padding(.top, 4)
    }

    private func isoReadout(_ current: ExposureSetting, recommendation: Recommendation) -> String {
        if recommendation.usesAutoISO && draft == nil {
            return "\(Int(current.iso.rounded()))"
        }
        return "\(Int(current.iso.rounded()))"
    }

    private func autoCaption(_ recommendation: Recommendation) -> String? {
        guard recommendation.usesAutoISO, draft == nil, let minISO = recommendation.autoISOMin, let maxISO = recommendation.autoISOMax else {
            return nil
        }
        return store.text(UICopy.autoISO(min: Int(minISO.rounded()), max: Int(maxISO.rounded())))
    }

    private func parameterList(_ recommendation: Recommendation) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(ParameterGroup.allCases, id: \.rawValue) { group in
                let rows = recommendation.parameters.filter { $0.group == group }
                if !rows.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(group.title.resolve(store.language))
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        ForEach(rows) { row in
                            ReasonRow(title: row.title, value: row.value, reason: row.reason)
                        }
                    }
                }
            }
        }
    }

    private func tips(_ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.text(UICopy.tips))
                .font(.headline)
                .foregroundStyle(Theme.ink)
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(Theme.amber)
                            .frame(width: 6, height: 6)
                            .padding(.top, 6)
                        Text(line)
                            .font(.footnote)
                            .foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func adjustSection(
        recommendation: Recommendation,
        current: ExposureSetting,
        trade: ExposureTradeoff
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(store.text(UICopy.adjust))
                .font(.headline)
                .foregroundStyle(Theme.ink)
            Text(store.text(UICopy.adjustNote))
                .font(.footnote)
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 12) {
                DialRow(
                    title: ExposureParameter.aperture.title.resolve(store.language),
                    value: ExposureFormat.aperture(current.aperture),
                    decreaseTitle: store.text(UICopy.wider),
                    increaseTitle: store.text(UICopy.smaller),
                    decrease: { edit(.aperture, to: ExposureGrid.nextAperture(after: current.aperture, wider: true, lensMax: recommendation.context.lensMaxAperture), recommendation: recommendation, current: current) },
                    increase: { edit(.aperture, to: ExposureGrid.nextAperture(after: current.aperture, wider: false, lensMax: recommendation.context.lensMaxAperture), recommendation: recommendation, current: current) }
                )
                DialRow(
                    title: ExposureParameter.shutter.title.resolve(store.language),
                    value: ExposureFormat.shutter(current.shutter),
                    decreaseTitle: store.text(UICopy.slower),
                    increaseTitle: store.text(UICopy.faster),
                    decrease: { edit(.shutter, to: ExposureGrid.nextShutter(after: current.shutter, faster: false), recommendation: recommendation, current: current) },
                    increase: { edit(.shutter, to: ExposureGrid.nextShutter(after: current.shutter, faster: true), recommendation: recommendation, current: current) }
                )
                DialRow(
                    title: ExposureParameter.iso.title.resolve(store.language),
                    value: ExposureFormat.iso(current.iso),
                    decreaseTitle: store.text(UICopy.lower),
                    increaseTitle: store.text(UICopy.higher),
                    decrease: { edit(.iso, to: ExposureGrid.nextISO(after: current.iso, higher: false), recommendation: recommendation, current: current) },
                    increase: { edit(.iso, to: ExposureGrid.nextISO(after: current.iso, higher: true), recommendation: recommendation, current: current) }
                )
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            Toggle(isOn: $keepExposure) {
                Text(store.text(UICopy.keepExposure))
                    .foregroundStyle(Theme.ink)
            }
            .tint(Theme.amber)

            if keepExposure {
                Picker(store.text(UICopy.compensateWith), selection: $compensate) {
                    ForEach(ExposureParameter.allCases) { parameter in
                        Text(parameter.title.resolve(store.language)).tag(parameter)
                    }
                }
                .pickerStyle(.segmented)
            }

            Text(deltaText(trade.brightnessDeltaStops))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(abs(trade.brightnessDeltaStops) < 0.05 ? Theme.good : Theme.amber)

            if let changed = draft, changed != recommendation.exposure {
                ForEach(trade.warnings) { warning in
                    WarningCard(warning: warning)
                }
            }

            Button(store.text(UICopy.reset)) {
                draft = nil
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.amber)
        }
    }

    private func edit(
        _ parameter: ExposureParameter,
        to value: Double,
        recommendation: Recommendation,
        current: ExposureSetting
    ) {
        let trade = ExposureAdjuster.apply(
            baseline: recommendation.exposure,
            current: current,
            change: parameter,
            to: value,
            keepExposureEqual: keepExposure,
            compensateUsing: compensate,
            context: recommendation.context,
            language: store.language
        )
        draft = trade.setting
    }

    private func deltaText(_ stops: Double) -> String {
        if abs(stops) < 0.05 {
            return store.text(UICopy.deltaEven)
        }
        let magnitude = ExposureFormat.stops(abs(stops))
        if stops > 0 {
            return store.text(UICopy.brighter(magnitude))
        }
        return store.text(UICopy.darker(magnitude))
    }
}
