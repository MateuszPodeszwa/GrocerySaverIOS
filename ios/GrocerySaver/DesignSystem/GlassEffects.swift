import SwiftUI

// MARK: - Liquid Glass helpers (iOS 26 `.glassEffect` API)
//
// The prototype's `glass(t)` helper (theme.jsx) painted a translucent,
// blurred, shine-edged surface by hand. On iOS 26 we use the real Liquid
// Glass system material via `.glassEffect`, which gives the same
// translucency plus the system's adaptive tinting, specular highlights and
// morphing behavior for free.

extension View {
    /// Applies the standard Liquid Glass material in a rounded-rectangle shape.
    /// Used for cards-on-glass surfaces like the tab bar and floating headers.
    func gsGlassEffect(cornerRadius: CGFloat = 22, tint: Color? = nil, interactive: Bool = false) -> some View {
        var glass = Glass.regular
        if let tint { glass = glass.tint(tint) }
        if interactive { glass = glass.interactive() }
        return self.glassEffect(glass, in: .rect(cornerRadius: cornerRadius, style: .continuous))
    }

    /// Applies the standard Liquid Glass material in a capsule/circle shape.
    /// Used for pill buttons and icon buttons (mirrors `IOSGlassPill`).
    func gsGlassCapsule(tint: Color? = nil, interactive: Bool = false) -> some View {
        var glass = Glass.regular
        if let tint { glass = glass.tint(tint) }
        if interactive { glass = glass.interactive() }
        return self.glassEffect(glass, in: .capsule)
    }

    /// Lighter-weight translucency for incidental chips drawn over imagery
    /// (camera overlay buttons, scan-state pills) where a full glass
    /// element would be too heavy. Falls back to a system Material.
    func gsThinGlass(cornerRadius: CGFloat = 16) -> some View {
        self
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

/// Groups multiple glass elements so they share lensing/morphing, matching
/// how the tab bar's center scan button visually fuses with the bar.
struct GSGlassGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            content
        }
    }
}
