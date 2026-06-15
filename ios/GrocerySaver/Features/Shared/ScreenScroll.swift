import SwiftUI

/// Standard scrolling screen container: themed (optionally gradient) background,
/// horizontal gutters, and bottom inset so content clears the floating tab bar.
/// Mirrors `ScreenScroll` in the prototype.
struct ScreenScroll<Content: View>: View {
    let theme: AppTheme
    var gradient: Bool = false
    var horizontalPadding: CGFloat = 18
    var bottomInset: CGFloat = 96
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                content()
            }
            .padding(.horizontal, horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, bottomInset)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(background.ignoresSafeArea())
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private var background: some View {
        if gradient {
            ZStack { theme.bg; theme.bgGradient }
        } else {
            theme.bg
        }
    }
}

/// Convenience for resolving a `Store` from its id within a view (smart switches,
/// list groups, etc. carry `StoreID`s rather than object references).
struct StoreLookup {
    private let byID: [StoreID: Store]
    init(_ stores: [Store]) { byID = Dictionary(stores.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a }) }
    subscript(_ id: StoreID) -> Store? { byID[id] }
}
