import SwiftUI

/// Monogram tile for a store — mirrors `StoreBadge` in ui.jsx.
struct StoreBadgeView: View {
    let store: Store
    var size: CGFloat = 38
    var radius: CGFloat = 11

    var body: some View {
        let hex = BrandColor.storeHexValue(store.id)
        Text(store.shortCode)
            .font(.system(size: size * 0.36, weight: .bold))
            .tracking(0.3)
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [Color(hex: hex), Color.shade(hex, -18)], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center),
                        lineWidth: 1
                    )
            )
    }
}
