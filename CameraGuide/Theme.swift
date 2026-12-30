import SwiftUI
import UIKit

enum Theme {
    static let background = Color.adaptive(light: (0.957, 0.937, 0.902), dark: (0.102, 0.086, 0.071))
    static let card = Color.adaptive(light: (0.969, 0.953, 0.922), dark: (0.129, 0.110, 0.090))
    static let inset = Color.adaptive(light: (0.922, 0.894, 0.839), dark: (0.133, 0.118, 0.098))
    static let ink = Color.adaptive(light: (0.165, 0.141, 0.110), dark: (0.929, 0.902, 0.855))
    static let muted = Color.adaptive(light: (0.427, 0.396, 0.345), dark: (0.639, 0.596, 0.533))
    static let accent = Color(red: 0.851, green: 0.467, blue: 0.341)
    static let accentInk = Color.adaptive(light: (0.165, 0.094, 0.071), dark: (0.102, 0.071, 0.055))
    static let danger = Color.adaptive(light: (0.710, 0.290, 0.220), dark: (0.878, 0.541, 0.463))
    static let good = Color.adaptive(light: (0.310, 0.420, 0.243), dark: (0.718, 0.769, 0.541))
    static let line = Color.adaptive(light: (0.812, 0.769, 0.698), dark: (0.239, 0.204, 0.169))
    static let amber = accent
}

extension Color {
    static func adaptive(light: (Double, Double, Double), dark: (Double, Double, Double)) -> Color {
        Color(uiColor: UIColor { trait in
            let rgb = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: rgb.0, green: rgb.1, blue: rgb.2, alpha: 1)
        })
    }
}

extension Font {
    static func terminal(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .monospaced).weight(weight)
    }
}

struct TerminalCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Theme.card)
            .overlay(Rectangle().stroke(Theme.line, lineWidth: 1))
    }
}

extension View {
    func terminalCard() -> some View {
        modifier(TerminalCard())
    }
}
