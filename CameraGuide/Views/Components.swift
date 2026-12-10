import CameraGuideCore
import SwiftUI

struct SceneCard: View {
    var symbol: String
    var title: String
    var subtitle: String
    var badge: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: symbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.amber)
                    .frame(width: 36, height: 36)
                    .background(Theme.amber.opacity(0.14), in: Circle())
                Spacer()
                if let badge {
                    Text(badge)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.amber)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.amber.opacity(0.12), in: Capsule())
                }
            }
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.ink)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(mode)
                    .font(.system(size: 54, weight: .medium, design: .serif))
                    .foregroundStyle(Theme.amber)
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("EV \(ev)")
                    Text("EC \(compensation)")
                }
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(Theme.muted)
            }
            HStack(spacing: 8) {
                meterColumn("f", aperture)
                meterColumn("t", shutter)
                meterColumn("ISO", iso)
            }
            if let autoISO {
                Text(autoISO)
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(18)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private func meterColumn(_ caption: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(caption)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.muted)
            Text(value)
                .font(.system(size: 22, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                Spacer(minLength: 12)
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.trailing)
            }
            Text(reason)
                .font(.footnote)
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct WarningCard: View {
    var warning: PhotoWarning

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: warning.severity == .info ? "info.circle" : "exclamationmark.triangle")
                .foregroundStyle(color)
            Text(warning.message)
                .font(.footnote)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var color: Color {
        switch warning.severity {
        case .info: return Theme.amber
        case .caution: return Theme.amber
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
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                Text(value)
                    .font(.system(.title3, design: .rounded).weight(.medium))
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
                .font(.subheadline.weight(.semibold))
                .frame(minWidth: 64, minHeight: 44)
                .background(Theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .foregroundStyle(Theme.amber)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
