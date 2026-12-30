import CameraGuideCore
import SwiftUI

struct HomeView: View {
    @Environment(GuideStore.self) private var store
    @State private var showGear = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    searchField
                    if let loadError = store.loadError {
                        Text(loadError)
                            .font(.terminal(.footnote))
                            .foregroundStyle(Theme.danger)
                    } else if store.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        sceneBrowser
                    } else if store.searchHits.isEmpty {
                        Text("> \(store.text(UICopy.searchEmpty))")
                            .font(.terminal(.subheadline))
                            .foregroundStyle(Theme.muted)
                            .padding(.top, 12)
                    } else {
                        searchResults
                    }
                    Text(store.text(UICopy.disclaimer))
                        .font(.terminal(.caption))
                        .foregroundStyle(Theme.muted)
                        .padding(.top, 8)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(store.text(UICopy.appName))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(Language.allCases) { language in
                            Button(language.shortTitle.resolve(store.language)) {
                                store.setLanguage(language)
                            }
                        }
                    } label: {
                        Text("[\(store.language.shortTitle.resolve(store.language))]")
                            .font(.terminal(.subheadline, weight: .semibold))
                    }
                    .accessibilityLabel(store.text(UICopy.language))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("[\(store.text(UICopy.gearButton))]") {
                        showGear = true
                    }
                    .font(.terminal(.subheadline, weight: .semibold))
                }
            }
            .sheet(isPresented: $showGear) {
                GearSheet()
            }
            .navigationDestination(for: SetupRoute.self) { route in
                SetupDestination(route: route)
            }
            .navigationDestination(for: ShootingRequest.self) { request in
                RecommendationView(request: request)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 10) {
                Text(">")
                    .font(.terminal(.title2, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 36, height: 36)
                    .overlay(Rectangle().stroke(Theme.accent, lineWidth: 1))
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.text(UICopy.appName))
                        .font(.terminal(.title, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                    Text(store.text(UICopy.subtitle))
                        .font(.terminal(.caption, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
            Text(store.text(UICopy.tagline))
                .font(.terminal(.subheadline))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            TerminalRule()
        }
        .padding(.top, 8)
    }

    private var searchField: some View {
        @Bindable var store = store
        return HStack(spacing: 8) {
            Text(">")
                .font(.terminal(.body, weight: .semibold))
                .foregroundStyle(Theme.accent)
            TextField(store.text(UICopy.searchPlaceholder), text: $store.query)
                .font(.terminal(.body))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(Theme.ink)
            if !store.query.isEmpty {
                Button {
                    store.query = ""
                } label: {
                    Text("[x]")
                        .font(.terminal(.caption, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.text(UICopy.reset))
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 48)
        .terminalCard()
    }

    private var sceneBrowser: some View {
        VStack(alignment: .leading, spacing: 18) {
            if !store.favorites.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHead(title: store.text(UICopy.favorites))
                    ForEach(store.favorites) { favorite in
                        HStack {
                            NavigationLink(value: favorite.request) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(favorite.name)
                                        .font(.terminal(.body))
                                        .foregroundStyle(Theme.ink)
                                    Text(store.catalog.scene(id: favorite.request.sceneID)?.name.resolved(store.language) ?? favorite.request.sceneID)
                                        .font(.terminal(.caption))
                                        .foregroundStyle(Theme.muted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                            Button(role: .destructive) {
                                store.deleteFavorite(favorite)
                            } label: {
                                Text("[del]")
                                    .font(.terminal(.caption, weight: .semibold))
                                    .foregroundStyle(Theme.muted)
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .terminalCard()
                    }
                }
            }
            ForEach(SceneCategory.allCases, id: \.rawValue) { category in
                let scenes = store.catalog.scenes(in: category)
                if !scenes.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHead(title: category.title.resolve(store.language))
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 8)], spacing: 8) {
                            ForEach(scenes) { scene in
                                NavigationLink(value: SetupRoute(sceneID: scene.id, variantID: nil, presetID: nil)) {
                                    SceneCard(
                                        symbol: scene.symbol,
                                        title: scene.name.resolved(store.language),
                                        subtitle: scene.summary.resolved(store.language),
                                        badge: nil
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    private var searchResults: some View {
        LazyVStack(spacing: 8) {
            ForEach(store.searchHits) { hit in
                NavigationLink(value: route(for: hit)) {
                    SceneCard(
                        symbol: hit.symbol,
                        title: hit.title,
                        subtitle: hit.subtitle,
                        badge: badge(for: hit)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func badge(for hit: SearchHit) -> String {
        switch hit.kind {
        case .scene:
            return store.text(UICopy.sceneBadge)
        case .preset:
            return store.text(UICopy.presetBadge)
        }
    }

    private func route(for hit: SearchHit) -> SetupRoute {
        switch hit.kind {
        case .scene(let id):
            return SetupRoute(sceneID: id, variantID: nil, presetID: nil)
        case .preset(let id):
            let preset = store.catalog.preset(id: id)
            return SetupRoute(sceneID: preset?.sceneID ?? id, variantID: preset?.variantID, presetID: id)
        }
    }
}

private struct SetupDestination: View {
    @Environment(GuideStore.self) private var store
    var route: SetupRoute

    var body: some View {
        if let scene = store.catalog.scene(id: route.sceneID) {
            let preset = route.presetID.flatMap { store.catalog.preset(id: $0) }
            SetupView(
                sceneID: scene.id,
                initial: scene.makeRequest(variantID: route.variantID, gear: store.gear, preset: preset)
            )
        } else {
            Text(store.text(UICopy.missingScene))
                .font(.terminal(.body))
                .foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.background.ignoresSafeArea())
        }
    }
}

struct GearSheet: View {
    @Environment(GuideStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var sensor: SensorFormat = .fullFrame
    @State private var stabilization: Stabilization = .ibis
    @State private var baseISO = 100.0
    @State private var stops = 3.0
    @State private var useMeasuredStops = false
    @State private var maxShutter = 1.0 / 8000
    @State private var syncSpeed = 1.0 / 200
    @State private var lenses: [SavedLens] = []
    @State private var lensName = ""
    @State private var focalMin = 24.0
    @State private var focalMax = 70.0
    @State private var apertureWide = 2.8
    @State private var apertureTele = 2.8

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SectionHead(title: store.text(UICopy.gearTitle))
                    Text(store.text(UICopy.gearNote))
                        .font(.terminal(.footnote))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    TerminalRule()
                    menuBlock(store.text(UICopy.fieldSensor)) {
                        Picker(store.text(UICopy.fieldSensor), selection: $sensor) {
                            ForEach(SensorFormat.allCases) { item in
                                Text(item.title.resolve(store.language)).tag(item)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    menuBlock(store.text(UICopy.fieldStabilization)) {
                        Picker(store.text(UICopy.fieldStabilization), selection: $stabilization) {
                            ForEach(Stabilization.allCases) { item in
                                Text(item.title.resolve(store.language)).tag(item)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    menuBlock(store.text(UICopy.baseISO)) {
                        Picker(store.text(UICopy.baseISO), selection: $baseISO) {
                            ForEach([64.0, 100.0, 200.0, 400.0], id: \.self) { value in
                                Text("\(Int(value))").tag(value)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    BracketToggle(title: store.text(UICopy.trustedStops), isOn: $useMeasuredStops)
                    if useMeasuredStops {
                        Stepper(value: $stops, in: 0.0...8.0, step: 0.5) {
                            Text(ExposureFormat.stops(stops))
                                .font(.terminal(.body))
                                .foregroundStyle(Theme.ink)
                        }
                        .padding(12)
                        .terminalCard()
                    }
                    menuBlock(store.text(UICopy.maxShutter)) {
                        Picker(store.text(UICopy.maxShutter), selection: $maxShutter) {
                            Text("1/4000").tag(1.0 / 4000)
                            Text("1/8000").tag(1.0 / 8000)
                        }
                        .pickerStyle(.menu)
                    }
                    menuBlock(store.text(UICopy.syncSpeed)) {
                        Picker(store.text(UICopy.syncSpeed), selection: $syncSpeed) {
                            Text("1/160").tag(1.0 / 160)
                            Text("1/200").tag(1.0 / 200)
                            Text("1/250").tag(1.0 / 250)
                        }
                        .pickerStyle(.menu)
                    }
                    SectionHead(title: store.text(UICopy.lenses))
                    if lenses.isEmpty {
                        Text(store.language == .en ? "> No saved lenses yet." : "> 还没有保存的镜头。")
                            .font(.terminal(.footnote))
                            .foregroundStyle(Theme.muted)
                    }
                    ForEach(lenses) { lens in
                        HStack {
                            Text("\(lens.name)  \(Int(lens.focalMin))–\(Int(lens.focalMax)) mm")
                                .font(.terminal(.subheadline))
                                .foregroundStyle(Theme.ink)
                            Spacer()
                            Button {
                                lenses.removeAll { $0.id == lens.id }
                            } label: {
                                Text("[del]")
                                    .font(.terminal(.caption, weight: .semibold))
                                    .foregroundStyle(Theme.muted)
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 12)
                        .terminalCard()
                    }
                    HStack(spacing: 8) {
                        Text(">")
                            .font(.terminal(.body, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                        TextField(store.text(UICopy.lensName), text: $lensName)
                            .font(.terminal(.body))
                            .foregroundStyle(Theme.ink)
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 48)
                    .terminalCard()
                    stepperRow("\(store.language == .en ? "Wide" : "广角") \(Int(focalMin)) mm", value: $focalMin, range: 8.0...focalMax, step: 1.0)
                    stepperRow("\(store.language == .en ? "Tele" : "长焦") \(Int(focalMax)) mm", value: $focalMax, range: focalMin...800.0, step: 1.0)
                    stepperRow("\(store.language == .en ? "Wide aperture" : "广角光圈") f/\(ExposureFormat.stops(apertureWide))", value: $apertureWide, range: 0.95...8.0, step: 0.1)
                    stepperRow("\(store.language == .en ? "Tele aperture" : "长焦光圈") f/\(ExposureFormat.stops(apertureTele))", value: $apertureTele, range: 0.95...8.0, step: 0.1)
                    Button(store.text(UICopy.addLens)) {
                        let name = lensName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return }
                        lenses.append(SavedLens(name: name, focalMin: focalMin, focalMax: max(focalMin, focalMax), apertureWide: apertureWide, apertureTele: apertureTele))
                        lensName = ""
                    }
                    .font(.terminal(.subheadline, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .overlay(Rectangle().stroke(Theme.line, lineWidth: 1))
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(store.text(UICopy.gearButton))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(store.text(UICopy.saveGear)) {
                        var gear = store.gear
                        gear.sensor = sensor
                        gear.stabilization = stabilization
                        gear.baseISO = baseISO
                        gear.stabilizationStops = useMeasuredStops ? stops : nil
                        gear.maxShutter = maxShutter
                        gear.syncSpeed = syncSpeed
                        gear.lenses = lenses
                        store.setGear(gear)
                        dismiss()
                    }
                    .font(.terminal(.body, weight: .semibold))
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.text(UICopy.done)) { dismiss() }
                        .font(.terminal(.body))
                }
            }
        }
        .onAppear {
            sensor = store.gear.sensor ?? .fullFrame
            stabilization = store.gear.stabilization ?? .ibis
            baseISO = store.gear.baseISO
            useMeasuredStops = store.gear.stabilizationStops != nil
            stops = store.gear.stabilizationStops ?? stabilization.conservativeStops
            maxShutter = store.gear.maxShutter
            syncSpeed = store.gear.syncSpeed
            lenses = store.gear.lenses
        }
        .presentationDetents([.large])
    }

    private func menuBlock<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(title)
                .font(.terminal(.body))
                .foregroundStyle(Theme.ink)
            Spacer()
            content()
                .tint(Theme.accent)
        }
        .padding(12)
        .frame(minHeight: 44)
        .terminalCard()
    }

    private func stepperRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double) -> some View {
        Stepper(value: value, in: range, step: step) {
            Text(title)
                .font(.terminal(.subheadline))
                .foregroundStyle(Theme.ink)
        }
        .padding(12)
        .terminalCard()
    }
}
