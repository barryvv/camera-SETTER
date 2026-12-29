import Foundation

public enum CatalogError: Error, CustomStringConvertible, Equatable {
    case missingResource
    case decode(String)

    public var description: String {
        switch self {
        case .missingResource:
            return "catalog.json is missing from the package resources."
        case .decode(let message):
            return message
        }
    }
}

extension SceneCatalog {
    public static func loadBundled() throws -> SceneCatalog {
        let candidates = [
            Bundle.module.url(forResource: "catalog", withExtension: "json"),
            Bundle.main.url(forResource: "catalog", withExtension: "json"),
        ]
        guard let url = candidates.compactMap({ $0 }).first else {
            throw CatalogError.missingResource
        }
        let data = try Data(contentsOf: url)
        do {
            return try JSONDecoder().decode(SceneCatalog.self, from: data)
        } catch {
            throw CatalogError.decode(String(describing: error))
        }
    }
}
