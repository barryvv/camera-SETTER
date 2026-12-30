import CameraGuideCore
import SwiftUI

struct SceneCard: View {
    var symbol: String
    var title: String
    var subtitle: String
    var badge: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: symbol)
                    .font(.terminal(.body, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 28, height: 28)
                Spacer()
                if let badge {
                    Text("[\(badge)]")
                        .font(.terminal(.caption2, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
            Text(title)
                .font(.terminal(.headline, weight: .semibold))
                .foregroundStyle(Theme.ink)
            Text(subtitle)
                .font(.terminal(.caption))
                .foregroundStyle(Theme.muted)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .terminalCard()
    }
}

struct MeterPanel: View {
    var mode: String
    var aperture: String
    var shutter: String
    var iso: String
    var ev: String
    var compensation: String
    var autoISO: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(mode)
                    .font(.system(size: 36, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Theme.accent)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("EV \(ev)")
                    Text("EC \(compensation)")
                }
                .font(.terminal(.caption))
                .foregroundStyle(Theme.muted)
            }
            HStack(spacing: 0) {
                meterColumn("f", aperture)
                meterColumn("t", shutter)
                meterColumn("ISO", iso)
            }
            .overlay(Rectangle().stroke(Theme.line, lineWidth: 1))
            if let autoISO {
                Text(autoISO)
                    .font(.terminal(.footnote))
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(12)
        .background(Theme.inset)
        .overlay(Rectangle().stroke(Theme.line, lineWidth: 1))
    }

    private func meterColumn(_ caption: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(caption)
                .font(.terminal(.caption2, weight: .semibold))
                .foregroundStyle(Theme.muted)
            Text(value)
                .font(.terminal(.title3, weight: .medium))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .trailing) {
            Rectangle().fill(Theme.line).frame(width: 1)
        }
    }
}

struct ReasonRow: View {
    var title: String
    var value: String
    var reason: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.terminal(.subheadline))
                    .foregroundStyle(Theme.muted)
                Spacer(minLength: 12)
                Text(value)
                    .font(.terminal(.subheadline, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.trailing)
            }
            Text(reason)
                .font(.terminal(.footnote))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .terminalCard()
    }
}

struct WarningCard: View {
    var warning: PhotoWarning

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(warning.severity == .info ? "i" : "!")
                .font(.terminal(.footnote, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 16)
            Text(warning.message)
                .font(.terminal(.footnote))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(Rectangle().stroke(color.opacity(0.7), lineWidth: 1))
    }

    private var color: Color {
        switch warning.severity {
        case .info: return Theme.accent
        case .caution: return Theme.accent
        case .serious: return Theme.danger
        }
    }
}

struct DialRow: View {
    var title: String
    var value: String
    var decreaseTitle: String
    var increaseTitle: String
    var decrease: () -> Void
    var increase: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.terminal(.caption))
                    .foregroundStyle(Theme.muted)
                Text(value)
                    .font(.terminal(.title3, weight: .medium))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer()
            dialButton(decreaseTitle, action: decrease)
            dialButton(increaseTitle, action: increase)
        }
    }

    private func dialButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.terminal(.subheadline, weight: .semibold))
                .frame(minWidth: 64, minHeight: 44)
                .overlay(Rectangle().stroke(Theme.line, lineWidth: 1))
                .foregroundStyle(Theme.accent)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct SectionHead: View {
    var title: String

    var body: some View {
        Text("# \(title)")
            .font(.terminal(.subheadline, weight: .semibold))
            .foregroundStyle(Theme.accent)
    }
}

struct TerminalRule: View {
    var body: some View {
        Text("────────────────────────────────")
            .font(.terminal(.caption2))
            .foregroundStyle(Theme.line)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()
    }
}

struct BracketToggle: View {
    var title: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack {
                Text(isOn ? "[x]" : "[ ]")
                    .font(.terminal(.body, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                Text(title)
                    .font(.terminal(.body))
                    .foregroundStyle(Theme.ink)
                Spacer()
            }
            .frame(minHeight: 44)
            .padding(.horizontal, 12)
            .terminalCard()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? AccessibilityTraits.isSelected : AccessibilityTraits())
    }
}
