import SwiftUI

// MARK: - Color(hex:)

extension Color {
    /// Creates a color from a "#RRGGBB" or "#RRGGBBAA" hex string.
    init(hex: String, opacity: Double = 1) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        s.removeAll { $0 == "#" }
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)

        let r, g, b, a: Double
        switch s.count {
        case 8:
            r = Double((value >> 24) & 0xFF) / 255
            g = Double((value >> 16) & 0xFF) / 255
            b = Double((value >> 8) & 0xFF) / 255
            a = Double(value & 0xFF) / 255
        default:
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = opacity
        }
        self = Color(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    /// Lightens (positive `pct`) or darkens (negative `pct`) a hex color, matching the
    /// `shade()` helper from the prototype's ui.jsx.
    static func shade(_ hex: String, _ pct: Double) -> Color {
        var s = hex
        s.removeAll { $0 == "#" }
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)
        var r = Double((value >> 16) & 0xFF)
        var g = Double((value >> 8) & 0xFF)
        var b = Double(value & 0xFF)
        r = min(255, max(0, r + r * pct / 100))
        g = min(255, max(0, g + g * pct / 100))
        b = min(255, max(0, b + b * pct / 100))
        return Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255, opacity: 1)
    }
}

// MARK: - Appearance mode (in-app toggle, independent of system setting)

enum AppearanceMode: String, CaseIterable {
    case light, dark

    var colorScheme: ColorScheme {
        self == .dark ? .dark : .light
    }
}

// MARK: - AppTheme — design tokens (mirrors theme.jsx lightTheme / darkTheme)

struct AppTheme {
    let mode: AppearanceMode

    // Brand
    let accent: Color
    let accentDeep: Color
    let up: Color
    let down: Color
    let warn: Color
    let gold: Color
    let accentSoft: Color
    let accentText: Color

    // Surfaces
    let bg: Color
    let bgGradient: LinearGradient
    let card: Color
    let cardElevated: Color
    let fill: Color
    let fillStrong: Color

    // Text
    let label: Color
    let secondary: Color
    let tertiary: Color
    let quaternary: Color
    let separator: Color

    // Glass
    let glassTint: Color
    let glassBorder: Color

    var isDark: Bool { mode == .dark }

    /// Base tint used for card drop shadows (`shadow`/`shadowSoft` in theme.jsx).
    var shadowTint: Color {
        isDark ? .black : Color(hex: "101820")
    }

    // MARK: Palettes

    static let light = AppTheme(
        mode: .light,
        accent: Color(hex: "15A85A"),
        accentDeep: Color(hex: "0C7C41"),
        up: Color(hex: "34C759"),
        down: Color(hex: "FF3B30"),
        warn: Color(hex: "FF9F0A"),
        gold: Color(hex: "E8B23A"),
        accentSoft: Color(hex: "15A85A", opacity: 0.12),
        accentText: Color(hex: "0C7C41"),
        bg: Color(hex: "F2F2F6"),
        bgGradient: LinearGradient(colors: [Color(hex: "EEF6F0"), Color(hex: "F2F2F6")], startPoint: .top, endPoint: .init(x: 0.5, y: 0.38)),
        card: Color(hex: "FFFFFF"),
        cardElevated: Color(hex: "FFFFFF"),
        fill: Color(hex: "767680", opacity: 0.10),
        fillStrong: Color(hex: "767680", opacity: 0.16),
        label: Color(hex: "0C1116"),
        secondary: Color(hex: "3C3C43", opacity: 0.6),
        tertiary: Color(hex: "3C3C43", opacity: 0.32),
        quaternary: Color(hex: "3C3C43", opacity: 0.16),
        separator: Color(hex: "3C3C43", opacity: 0.13),
        glassTint: Color(hex: "FFFFFF", opacity: 0.72),
        glassBorder: Color(hex: "FFFFFF", opacity: 0.7)
    )

    static let dark = AppTheme(
        mode: .dark,
        accent: Color(hex: "2DD46F"),
        accentDeep: Color(hex: "1E9E52"),
        up: Color(hex: "34D058"),
        down: Color(hex: "FF453A"),
        warn: Color(hex: "FFD60A"),
        gold: Color(hex: "F2C661"),
        accentSoft: Color(hex: "2DD46F", opacity: 0.16),
        accentText: Color(hex: "46E183"),
        bg: Color(hex: "000000"),
        bgGradient: LinearGradient(colors: [Color(hex: "0B1A12"), Color(hex: "000000")], startPoint: .top, endPoint: .init(x: 0.5, y: 0.42)),
        card: Color(hex: "1C1C1E"),
        cardElevated: Color(hex: "2C2C2E"),
        fill: Color(hex: "767680", opacity: 0.24),
        fillStrong: Color(hex: "767680", opacity: 0.36),
        label: Color(hex: "FFFFFF"),
        secondary: Color(hex: "EBEBF5", opacity: 0.62),
        tertiary: Color(hex: "EBEBF5", opacity: 0.34),
        quaternary: Color(hex: "EBEBF5", opacity: 0.18),
        separator: Color(hex: "545458", opacity: 0.55),
        glassTint: Color(hex: "222226", opacity: 0.66),
        glassBorder: Color(hex: "FFFFFF", opacity: 0.14)
    )

    static func resolve(_ mode: AppearanceMode) -> AppTheme {
        mode == .dark ? .dark : .light
    }
}

// MARK: - Store / category brand colors (mirrors data.jsx)

enum BrandColor {
    /// Hex strings (not `Color`) so badges can derive a darker shade for gradients.
    static let storeHex: [StoreID: String] = [
        .fresh: "15A85A",
        .green: "3A8DDE",
        .valu: "E8893A",
        .corner: "A05CD6",
        .bulk: "D6485C",
    ]

    static func store(_ id: StoreID) -> Color {
        Color(hex: storeHex[id] ?? "8E8E93")
    }

    static let categories: [String: String] = [
        "Produce": "15A85A",
        "Meat": "D6485C",
        "Dairy": "3A8DDE",
        "Pantry": "E8893A",
        "Bakery": "A05CD6",
        "Other": "8E8E93",
    ]

    static func category(_ name: String) -> Color {
        Color(hex: categories[name] ?? "8E8E93")
    }
}

// MARK: - Theme environment

@Observable
final class ThemeManager {
    var mode: AppearanceMode {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: Self.storageKey) }
    }

    var theme: AppTheme { .resolve(mode) }

    init() {
        if let raw = UserDefaults.standard.string(forKey: Self.storageKey),
           let restored = AppearanceMode(rawValue: raw) {
            mode = restored
        } else {
            mode = .light
        }
    }

    func toggle() {
        mode = (mode == .dark) ? .light : .dark
    }

    private static let storageKey = "gs_theme"
}

// MARK: - Typography (mirrors SF / MONO usage in the prototype)

extension Font {
    /// Monospaced digits for prices, totals and stats — matches `MONO` in theme.jsx.
    static func gsMono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func gsRounded(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}
