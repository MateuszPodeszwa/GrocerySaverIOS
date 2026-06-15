import SwiftUI

/// Rounded surface container — mirrors `Card` in ui.jsx (radius 22, elevated shadow).
struct GSCard<Content: View>: View {
    let theme: AppTheme
    var padding: CGFloat = 16
    var elevated: Bool = false
    var action: (() -> Void)? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        let surface = content()
            .padding(padding)
            .background(elevated ? theme.cardElevated : theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .gsCardShadow(theme)

        if let action {
            Button(action: action) { surface }
                .buttonStyle(.plain)
                .gsPressScale()
        } else {
            surface
        }
    }
}
