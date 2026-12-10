import Foundation

/// UI language. Scene names and engine sentences both carry Chinese and English
/// so another locale can be added by extending `Loc` rather than hunting through views.
public enum Language: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case zhHans = "zh-Hans"
    case en

    public var id: String { rawValue }
}

public struct Loc: Equatable, Sendable {
    public var zh: String
    public var en: String

    public init(zh: String, en: String) {
        self.zh = zh
        self.en = en
    }

    public func resolve(_ language: Language) -> String {
        switch language {
        case .zhHans:
            return zh
        case .en:
            return en
        }
    }
}
