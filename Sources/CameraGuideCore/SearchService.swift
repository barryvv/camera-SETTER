import Foundation

public struct SearchHit: Identifiable, Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case scene(String)
        case preset(String)
    }

    public var id: String
    public var kind: Kind
    public var title: String
    public var subtitle: String
    public var symbol: String
    public var score: Int

    public init(id: String, kind: Kind, title: String, subtitle: String, symbol: String, score: Int) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.symbol = symbol
        self.score = score
    }
}

public struct SearchService: Sendable {
    public var catalog: SceneCatalog
    public var language: Language

    public init(catalog: SceneCatalog, language: Language) {
        self.catalog = catalog
        self.language = language
    }

    public func search(_ query: String) -> [SearchHit] {
        let normalized = Self.normalize(query)
        guard !normalized.isEmpty else { return [] }

        var hits: [SearchHit] = []
        for scene in catalog.scenes {
            let keywords = scene.keywords + scene.variants.flatMap(\.keywords)
            let pinyin = scene.pinyin + scene.variants.flatMap(\.pinyin)
            let score = Self.score(
                query: normalized,
                title: scene.name.resolved(language),
                keywords: keywords,
                pinyin: pinyin,
                summary: scene.summary.resolved(language),
                exactKeywordBoost: 96
            )
            guard score > 0 else { continue }
            hits.append(
                SearchHit(
                    id: "scene:\(scene.id)",
                    kind: .scene(scene.id),
                    title: scene.name.resolved(language),
                    subtitle: scene.summary.resolved(language),
                    symbol: scene.symbol,
                    score: score
                )
            )
        }

        for preset in catalog.presets {
            var score = Self.score(
                query: normalized,
                title: preset.title.resolved(language),
                keywords: preset.keywords,
                pinyin: preset.pinyin,
                summary: preset.detail.resolved(language),
                exactKeywordBoost: 110
            )
            if Self.normalize(preset.title.resolved(language)) == normalized {
                score = max(score, 112)
            }
            guard score > 0 else { continue }
            let symbol = catalog.scene(id: preset.sceneID)?.symbol ?? "magnifyingglass"
            hits.append(
                SearchHit(
                    id: "preset:\(preset.id)",
                    kind: .preset(preset.id),
                    title: preset.title.resolved(language),
                    subtitle: preset.detail.resolved(language),
                    symbol: symbol,
                    score: score
                )
            )
        }

        return hits.sorted {
            if $0.score != $1.score { return $0.score > $1.score }
            return $0.title < $1.title
        }
    }

    static func normalize(_ raw: String) -> String {
        let folded = raw.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        let filtered = folded.unicodeScalars.filter { scalar in
            !CharacterSet.whitespacesAndNewlines.contains(scalar)
                && scalar != "-"
                && scalar != "_"
                && scalar != "·"
        }
        return String(String.UnicodeScalarView(filtered)).lowercased()
    }

    private static func score(
        query: String,
        title: String,
        keywords: [String],
        pinyin: [String],
        summary: String,
        exactKeywordBoost: Int
    ) -> Int {
        var best = 0
        let normalizedTitle = normalize(title)
        if normalizedTitle == query {
            best = max(best, 100)
        } else if normalizedTitle.contains(query) {
            best = max(best, 86)
        }
        for keyword in keywords {
            let normalized = normalize(keyword)
            if normalized == query {
                best = max(best, exactKeywordBoost)
            } else if normalized.contains(query) || (query.contains(normalized) && normalized.count >= 2) {
                best = max(best, 80)
            }
        }
        let latin = query.unicodeScalars.allSatisfy { $0.value < 128 }
        if !latin || query.count >= 2 {
            for syllable in pinyin {
                let normalized = normalize(syllable)
                if normalized == query {
                    best = max(best, 92)
                } else if normalized.hasPrefix(query) || normalized.contains(query) {
                    best = max(best, 74)
                }
            }
            let normalizedSummary = normalize(summary)
            if normalizedSummary.contains(query) {
                best = max(best, 46)
            }
        }
        return best
    }
}
