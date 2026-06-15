import SwiftUI

/// Circular glass icon button — mirrors `IconBtn` in screen-home.jsx.
struct GSIconButton: View {
    let theme: AppTheme
    let icon: GSIcon.Name
    var size: CGFloat = 40
    var filled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GSIcon(name: icon, filled: filled, size: 20, weight: .semibold)
                .foregroundStyle(theme.label)
                .frame(width: size, height: size)
                .gsGlassCapsule(interactive: true)
                .gsSoftShadow(theme)
        }
        .buttonStyle(.plain)
        .gsPressScale()
    }
}
