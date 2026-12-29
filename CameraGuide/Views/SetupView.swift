import CameraGuideCore
import SwiftUI

struct SetupView: View {
    @Environment(GuideStore.self) private var store
    let sceneID: String
    @State private var draft: ShootingRequest

    init(sceneID: String, initial: ShootingRequest) {
        self.sceneID = sceneID
        _draft = State(initialValue: initial)
    }

    var body: some View {
        let scene = store.catalog.scene(id: sceneID)
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let scene {
                    Text(scene.summary.resolved(store.language))
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    if scene.variants.count > 1 {
                        variantPicker(scene)
                    }
                }
                conditionSection
                gearSection
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(store.catalog.scene(id: sceneID)?.name.resolved(store.language) ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            NavigationLink(value: draft) {
                Text(store.text(UICopy.recommend))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Theme.amber, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(Color.black.opacity(0.88))
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 8)
            .background(Theme.background.opacity(0.94))
        }
        .onChange(of: draft.sensor) { _, newValue in
            var gear = store.gear
            gear.sensor = newValue
            store.setGear(gear)
        }
        .onChange(of: draft.stabilization) { _, newValue in
            var gear = store.gear
            gear.stabilization = newValue
            store.setGear(gear)
        }
    }

    private func variantPicker(_ scene: ShootingScene) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.text(UICopy.sectionVariant))
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.muted)
            Picker(store.text(UICopy.sectionVariant), selection: variantBinding(scene)) {
                ForEach(scene.variants) { variant in
                    Text(variant.name.resolved(store.language)).tag(Optional<String>.some(variant.id))
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private func variantBinding(_ scene: ShootingScene) -> Binding<String?> {
        Binding(
            get: { draft.variantID ?? scene.variants.first?.id },
            set: { newValue in
                guard let newValue else { return }
                let next = scene.makeRequest(variantID: newValue, gear: store.gear)
                var merged = next
                merged.sensor = draft.sensor
                merged.stabilization = draft.stabilization
                draft = merged
            }
        )
    }

    private var conditionSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(store.text(UICopy.sectionEnvironment))
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.ink)
            menuRow(UICopy.fieldLight, selection: $draft.light)
            menuRow(UICopy.fieldWeather, selection: $draft.weather)
            segmented(UICopy.fieldMotion, selection: $draft.motion)
            segmented(UICopy.fieldSupport, selection: $draft.support)
            Toggle(isOn: $draft.backlight) {
                Text(store.text(UICopy.backlight))
                    .foregroundStyle(Theme.ink)
            }
            .tint(Theme.amber)
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var gearSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(store.text(UICopy.sectionGear))
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.ink)
            if !store.gear.lenses.isEmpty {
                lensControl
            }
            focalControl
            apertureControl
            segmented(UICopy.fieldSensor, selection: $draft.sensor)
            menuRow(UICopy.fieldStabilization, selection: $draft.stabilization)
            flashControl
        }
    }

    private var lensControl: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.text(UICopy.useLens))
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.muted)
            Picker(store.text(UICopy.useLens), selection: Binding(
                get: { draft.lensID ?? "" },
                set: { newValue in
                    if newValue.isEmpty {
                        draft.lensID = nil
                    } else if let lens = store.gear.lenses.first(where: { $0.id == newValue }) {
                        draft.apply(lens: lens)
                    }
                }
            )) {
                Text(store.text(UICopy.noLens)).tag("")
                ForEach(store.gear.lenses) { lens in
                    Text(lens.name).tag(lens.id)
                }
            }
            .pickerStyle(.menu)
            .tint(Theme.amber)
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var flashControl: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(store.text(UICopy.flashOn), isOn: $draft.flash.enabled)
                .tint(Theme.amber)
            if draft.flash.enabled {
                Picker(store.text(UICopy.flash), selection: $draft.flash.placement) {
                    Text(store.text(UICopy.onCamera)).tag(FlashPlacement.onCamera)
                    Text(store.text(UICopy.offCamera)).tag(FlashPlacement.offCamera)
                }
                .pickerStyle(.segmented)
                Stepper(value: $draft.flash.guideNumber, in: 10.0...80.0, step: 1.0) {
                    Text("\(store.text(UICopy.guideNumber)) \(Int(draft.flash.guideNumber))")
                }
                Stepper(value: $draft.flash.distanceMeters, in: 0.5...20.0, step: 0.5) {
                    Text("\(store.text(UICopy.flashDistance)) \(ExposureFormat.stops(draft.flash.distanceMeters))")
                }
                Stepper(value: $draft.flash.modifierStops, in: 0.0...3.0, step: 0.5) {
                    Text("\(store.text(UICopy.modifier)) \(ExposureFormat.stops(draft.flash.modifierStops))")
                }
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onChange(of: draft.flash) { _, flash in
            var gear = store.gear
            gear.flash = flash
            store.setGear(gear)
        }
    }

    private var focalControl: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(store.text(UICopy.fieldFocal))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text("\(Int(draft.focalLength.rounded())) mm")
                    .font(.system(.body, design: .rounded).weight(.medium))
                    .foregroundStyle(Theme.amber)
            }
            Slider(
                value: Binding(
                    get: { log10(max(draft.focalLength, 10.0)) },
                    set: { newValue in
                        draft.focalLength = pow(10, newValue).rounded()
                        if let id = draft.lensID, let lens = store.gear.lenses.first(where: { $0.id == id }) {
                            draft.apply(lens: lens)
                        }
                    }
                ),
                in: log10(10)...log10(800)
            )
            .tint(Theme.amber)
            Text(store.text(UICopy.equivalent(Int((draft.focalLength * draft.sensor.cropFactor).rounded()))))
                .font(.caption)
                .foregroundStyle(Theme.muted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach([16, 24, 35, 50, 85, 135, 200, 300, 400], id: \.self) { mm in
                        Button("\(mm)") {
                            draft.focalLength = Double(mm)
                            if let id = draft.lensID, let lens = store.gear.lenses.first(where: { $0.id == id }) {
                                draft.apply(lens: lens)
                            }
                        }
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 10)
                        .frame(minHeight: 36)
                        .background(
                            abs(draft.focalLength - Double(mm)) < 0.5 ? Theme.amber : Theme.background,
                            in: Capsule()
                        )
                        .foregroundStyle(abs(draft.focalLength - Double(mm)) < 0.5 ? Color.black : Theme.ink)
                    }
                }
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var apertureControl: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(store.text(UICopy.fieldMaxAperture))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text(ExposureFormat.aperture(draft.maxAperture))
                    .font(.system(.body, design: .rounded).weight(.medium))
                    .foregroundStyle(Theme.amber)
            }
            Slider(
                value: Binding(
                    get: { draft.maxAperture },
                    set: { draft.maxAperture = ExposureGrid.snapAperture($0, notFasterThan: 0.95) }
                ),
                in: 0.95...11
            )
            .tint(Theme.amber)
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func menuRow<T: CaseIterable & Hashable & Identifiable>(
        _ title: Loc,
        selection: Binding<T>
    ) -> some View where T.AllCases: RandomAccessCollection, T: RawRepresentable, T.RawValue == String {
        HStack {
            Text(store.text(title))
                .foregroundStyle(Theme.ink)
            Spacer()
            Picker(store.text(title), selection: selection) {
                ForEach(Array(T.allCases), id: \.id) { item in
                    Text(itemTitle(item)).tag(item)
                }
            }
            .pickerStyle(.menu)
            .tint(Theme.amber)
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func segmented<T: CaseIterable & Hashable & Identifiable>(
        _ title: Loc,
        selection: Binding<T>
    ) -> some View where T.AllCases: RandomAccessCollection {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.text(title))
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.muted)
            Picker(store.text(title), selection: selection) {
                ForEach(Array(T.allCases), id: \.id) { item in
                    Text(itemTitle(item)).tag(item)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private func itemTitle<T>(_ item: T) -> String {
        if let light = item as? LightCondition { return light.title.resolve(store.language) }
        if let weather = item as? Weather { return weather.title.resolve(store.language) }
        if let motion = item as? SubjectMotion { return motion.title.resolve(store.language) }
        if let support = item as? CameraSupport { return support.title.resolve(store.language) }
        if let sensor = item as? SensorFormat { return sensor.title.resolve(store.language) }
        if let stab = item as? Stabilization { return stab.title.resolve(store.language) }
        return String(describing: item)
    }
}
