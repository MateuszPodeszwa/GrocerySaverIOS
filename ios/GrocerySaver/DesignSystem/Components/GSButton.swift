import SwiftUI

enum GSButtonVariant {
    case primary, soft, fill, ghost, dark
}

enum GSButtonSize {
    case lg, sm

    var cornerRadius: CGFloat { self == .lg ? 16 : 13 }
    var verticalPadding: CGFloat { self == .lg ? 15 : 9 }
    var horizontalPadding: CGFloat { self == .lg ? 22 : 15 }
    var fontSize: CGFloat { self == .lg ? 17 : 15 }
    var iconSize: CGFloat { self == .lg ? 20 : 17 }
}

/// Mirrors `Button` in ui.jsx — five color variants, two sizes, optional leading icon.
struct GSButton: View {
    let title: String
    var icon: GSIcon.Name? = nil
    var variant: GSButtonVariant = .primary
    var size: GSButtonSize = .lg
    var fullWidth: Bool = false
    let theme: AppTheme
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    GSIcon(name: icon, filled: true, size: size.iconSize, weight: .semibold)
                }
                Text(title)
                    .font(.system(size: size.fontSize, weight: .bold))
                    .tracking(-0.2)
            }
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, size.verticalPadding)
            .padding(.horizontal, size.horizontalPadding)
            .foregroundStyle(foreground)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous))
            .shadow(color: shadowColor, radius: 16, x: 0, y: 6)
        }
        .buttonStyle(.plain)
        .gsPressScale()
    }

    private var foreground: Color {
        switch variant {
        case .primary: return .white
        case .soft: return theme.accentText
        case .fill: return theme.label
        case .ghost: return theme.accent
        case .dark: return theme.bg
        }
    }

    @ViewBuilder
    private var background: some View {
        switch variant {
        case .primary:
            LinearGradient(colors: [theme.accent, theme.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .soft:
            theme.accentSoft
        case .fill:
            theme.fill
        case .ghost:
            Color.clear
        case .dark:
            theme.label
        }
    }

    private var shadowColor: Color {
        variant == .primary ? theme.accent.opacity(0.25) : .clear
    }
}
