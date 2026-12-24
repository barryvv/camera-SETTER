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
    @State private var sensor: SensorFormat
    @State private var stabilization: Stabilization

    init() {
        _sensor = State(initialValue: .fullFrame)
        _stabilization = State(initialValue: .ibis)
    }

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
                } header: {
                    Text(store.text(UICopy.gearTitle))
                } footer: {
                    Text(store.text(UICopy.gearNote))
                }
            }
            .navigationTitle(store.text(UICopy.gearButton))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(store.text(UICopy.saveGear)) {
                        store.setGear(GearPreference(sensor: sensor, stabilization: stabilization))
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.text(UICopy.done)) { dismiss() }
                }
            }
        }
        .onAppear {
            sensor = store.gear.sensor ?? .fullFrame
            stabilization = store.gear.stabilization ?? .ibis
        }
        .presentationDetents([.medium])
    }
}
