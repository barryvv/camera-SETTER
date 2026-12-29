import CameraGuideCore
import SwiftUI

struct HomeView: View {
    @Environment(GuideStore.self) private var store
    @State private var showGear = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    searchField
                    if let loadError = store.loadError {
                        Text(loadError)
                            .font(.footnote)
                            .foregroundStyle(Theme.danger)
                    } else if store.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        sceneBrowser
                    } else if store.searchHits.isEmpty {
                        Text(store.text(UICopy.searchEmpty))
                            .font(.subheadline)
                            .foregroundStyle(Theme.muted)
                            .padding(.top, 12)
                    } else {
                        searchResults
                    }
                    Text(store.text(UICopy.disclaimer))
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                        .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(store.text(UICopy.appName))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(Language.allCases) { language in
                            Button(language.shortTitle.resolve(store.language)) {
                                store.setLanguage(language)
                            }
                        }
                    } label: {
                        Text(store.language.shortTitle.resolve(store.language))
                    }
                    .accessibilityLabel(store.text(UICopy.language))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(store.text(UICopy.gearButton)) {
                        showGear = true
                    }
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
            Text(store.text(UICopy.appName))
                .font(.system(.largeTitle, design: .serif).weight(.medium))
                .foregroundStyle(Theme.ink)
            Text(store.text(UICopy.subtitle))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.amber)
            Text(store.text(UICopy.tagline))
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 8)
    }

    private var searchField: some View {
        @Bindable var store = store
        return HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.muted)
            TextField(store.text(UICopy.searchPlaceholder), text: $store.query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(Theme.ink)
            if !store.query.isEmpty {
                Button {
                    store.query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.text(UICopy.reset))
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var sceneBrowser: some View {
        VStack(alignment: .leading, spacing: 22) {
            if !store.favorites.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text(store.text(UICopy.favorites))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                    ForEach(store.favorites) { favorite in
                        HStack {
                            NavigationLink(value: favorite.request) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(favorite.name)
                                        .foregroundStyle(Theme.ink)
                                    Text(store.catalog.scene(id: favorite.request.sceneID)?.name.resolved(store.language) ?? favorite.request.sceneID)
                                        .font(.caption)
                                        .foregroundStyle(Theme.muted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                            Button(role: .destructive) {
                                store.deleteFavorite(favorite)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(Theme.muted)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(store.text(UICopy.deleteFavorite))
                        }
                        .padding(14)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
            ForEach(SceneCategory.allCases, id: \.rawValue) { category in
                let scenes = store.catalog.scenes(in: category)
                if !scenes.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(category.title.resolve(store.language))
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Theme.ink)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 12)], spacing: 12) {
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
        LazyVStack(spacing: 12) {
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
            Form {
                Section {
                    Picker(store.text(UICopy.fieldSensor), selection: $sensor) {
                        ForEach(SensorFormat.allCases) { item in
                            Text(item.title.resolve(store.language)).tag(item)
                        }
                    }
                    Picker(store.text(UICopy.fieldStabilization), selection: $stabilization) {
                        ForEach(Stabilization.allCases) { item in
                            Text(item.title.resolve(store.language)).tag(item)
                        }
                    }
                    Picker(store.text(UICopy.baseISO), selection: $baseISO) {
                        ForEach([64.0, 100.0, 200.0, 400.0], id: \.self) { value in
                            Text("\(Int(value))").tag(value)
                        }
                    }
                    Toggle(store.text(UICopy.trustedStops), isOn: $useMeasuredStops)
                    if useMeasuredStops {
                        Stepper(value: $stops, in: 0.0...8.0, step: 0.5) {
                            Text(ExposureFormat.stops(stops))
                        }
                    }
                    Picker(store.text(UICopy.maxShutter), selection: $maxShutter) {
                        Text("1/4000").tag(1.0 / 4000)
                        Text("1/8000").tag(1.0 / 8000)
                    }
                    Picker(store.text(UICopy.syncSpeed), selection: $syncSpeed) {
                        Text("1/160").tag(1.0 / 160)
                        Text("1/200").tag(1.0 / 200)
                        Text("1/250").tag(1.0 / 250)
                    }
                } header: {
                    Text(store.text(UICopy.gearTitle))
                } footer: {
                    Text(store.text(UICopy.gearNote))
                }
                Section(store.text(UICopy.lenses)) {
                    ForEach(lenses) { lens in
                        Text("\(lens.name)  \(Int(lens.focalMin))–\(Int(lens.focalMax)) mm")
                    }
                    .onDelete { lenses.remove(atOffsets: $0) }
                    TextField(store.text(UICopy.lensName), text: $lensName)
                    Stepper("\(store.text(UICopy.lensWide)) \(Int(focalMin)) mm", value: $focalMin, in: 8.0...focalMax, step: 1.0)
                    Stepper("\(store.text(UICopy.lensTele)) \(Int(focalMax)) mm", value: $focalMax, in: focalMin...800.0, step: 1.0)
                    Stepper("\(store.text(UICopy.lensWideAperture)) f/\(ExposureFormat.stops(apertureWide))", value: $apertureWide, in: 0.95...8.0, step: 0.1)
                    Stepper("\(store.text(UICopy.lensTeleAperture)) f/\(ExposureFormat.stops(apertureTele))", value: $apertureTele, in: 0.95...8.0, step: 0.1)
                    Button(store.text(UICopy.addLens)) {
                        let name = lensName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return }
                        lenses.append(SavedLens(name: name, focalMin: focalMin, focalMax: max(focalMin, focalMax), apertureWide: apertureWide, apertureTele: apertureTele))
                        lensName = ""
                    }
                }
            }
            .navigationTitle(store.text(UICopy.gearButton))
            .navigationBarTitleDisplayMode(.inline)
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
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.text(UICopy.cancel)) { dismiss() }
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
}
