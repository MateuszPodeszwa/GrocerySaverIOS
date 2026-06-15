import SwiftUI

// MARK: - Shadow modifiers (mirrors `shadow` / `shadowSoft` in theme.jsx)

private struct GSCardShadow: ViewModifier {
    let theme: AppTheme
    func body(content: Content) -> some View {
        content
            .shadow(color: theme.shadowTint.opacity(theme.isDark ? 0.5 : 0.06), radius: 12, x: 0, y: 8)
            .shadow(color: theme.shadowTint.opacity(theme.isDark ? 0.4 : 0.05), radius: 1.5, x: 0, y: 1)
    }
}

private struct GSSoftShadow: ViewModifier {
    let theme: AppTheme
    func body(content: Content) -> some View {
        content.shadow(color: theme.shadowTint.opacity(theme.isDark ? 0.4 : 0.05), radius: 2.5, x: 0, y: 1)
    }
}

extension View {
    /// Two-layer elevated card shadow.
    func gsCardShadow(_ theme: AppTheme) -> some View { modifier(GSCardShadow(theme: theme)) }

    /// Subtle single-layer shadow for small floating controls.
    func gsSoftShadow(_ theme: AppTheme) -> some View { modifier(GSSoftShadow(theme: theme)) }
}

// MARK: - Press scale (mirrors the `onMouseDown` scale(0.97) micro-interaction)

struct GSPressScale: ViewModifier {
    @State private var pressed = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(pressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: pressed)
            .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity,
                pressing: { isPressing in pressed = isPressing },
                perform: {})
    }
}

extension View {
    func gsPressScale() -> some View { modifier(GSPressScale()) }
}
