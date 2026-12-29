import CameraGuideCore
import Observation
import SwiftUI

struct SetupRoute: Hashable {
    var sceneID: String
    var variantID: String?
    var presetID: String?
}

@MainActor
@Observable
final class GuideStore {
    var catalog: SceneCatalog
    var language: Language
    var query = ""
    var gear: GearPreference
    var favorites: [FavoriteShot]
    var loadError: String?

    init() {
        do {
            catalog = try SceneCatalog.loadBundled()
            loadError = nil
        } catch {
            catalog = SceneCatalog(scenes: [], presets: [])
            loadError = String(describing: error)
        }
        let defaults = UserDefaults.standard
        if let raw = defaults.string(forKey: Keys.language), let stored = Language(rawValue: raw) {
            language = stored
        } else {
            language = .zhHans
        }
        if let data = defaults.data(forKey: Keys.gear),
           let stored = try? JSONDecoder().decode(GearPreference.self, from: data) {
            gear = stored
        } else {
            gear = GearPreference()
        }
        if let data = defaults.data(forKey: Keys.favorites),
           let stored = try? JSONDecoder().decode([FavoriteShot].self, from: data) {
            favorites = stored
        } else {
            favorites = []
        }
    }

    func text(_ copy: Loc) -> String {
        copy.resolve(language)
    }

    func setLanguage(_ language: Language) {
        self.language = language
        UserDefaults.standard.set(language.rawValue, forKey: Keys.language)
    }

    func setGear(_ gear: GearPreference) {
        self.gear = gear
        if let data = try? JSONEncoder().encode(gear) {
            UserDefaults.standard.set(data, forKey: Keys.gear)
        }
    }

    var searchHits: [SearchHit] {
        SearchService(catalog: catalog, language: language).search(query)
    }

    func saveFavorite(name: String, request: ShootingRequest) {
        favorites.insert(FavoriteShot(name: name, request: request), at: 0)
        persistFavorites()
    }

    func deleteFavorite(_ favorite: FavoriteShot) {
        favorites.removeAll { $0.id == favorite.id }
        persistFavorites()
    }

    private func persistFavorites() {
        if let data = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(data, forKey: Keys.favorites)
        }
    }

    private enum Keys {
        static let language = "jingcan.language"
        static let gear = "jingcan.gear"
        static let favorites = "jingcan.favorites"
    }
}
