import Foundation

/// A market the app operates in. A region pins the **currency** and the
/// **locale** used for price formatting, and scopes the community price pool so
/// prices are never compared across currencies (e.g. Aldi UK in GBP vs Aldi DE
/// in EUR are kept separate). The ISO-3166 country code is the stable key.
struct AppRegion: Identifiable, Hashable, Codable {
    let code: String          // ISO 3166-1 alpha-2, e.g. "GB"
    let name: String
    let flag: String
    let currencyCode: String  // ISO 4217, e.g. "GBP"
    let localeIdentifier: String

    var id: String { code }

    var locale: Locale { Locale(identifier: localeIdentifier) }

    /// Curated launch markets. Extend as you expand; community data is keyed by
    /// the finer `regionCode` (country + admin area) so cities stay distinct.
    static let all: [AppRegion] = [
        AppRegion(code: "GB", name: "United Kingdom", flag: "🇬🇧", currencyCode: "GBP", localeIdentifier: "en_GB"),
        AppRegion(code: "IE", name: "Ireland", flag: "🇮🇪", currencyCode: "EUR", localeIdentifier: "en_IE"),
        AppRegion(code: "DE", name: "Germany", flag: "🇩🇪", currencyCode: "EUR", localeIdentifier: "de_DE"),
        AppRegion(code: "FR", name: "France", flag: "🇫🇷", currencyCode: "EUR", localeIdentifier: "fr_FR"),
        AppRegion(code: "ES", name: "Spain", flag: "🇪🇸", currencyCode: "EUR", localeIdentifier: "es_ES"),
        AppRegion(code: "IT", name: "Italy", flag: "🇮🇹", currencyCode: "EUR", localeIdentifier: "it_IT"),
        AppRegion(code: "NL", name: "Netherlands", flag: "🇳🇱", currencyCode: "EUR", localeIdentifier: "nl_NL"),
        AppRegion(code: "BE", name: "Belgium", flag: "🇧🇪", currencyCode: "EUR", localeIdentifier: "nl_BE"),
        AppRegion(code: "AT", name: "Austria", flag: "🇦🇹", currencyCode: "EUR", localeIdentifier: "de_AT"),
        AppRegion(code: "PT", name: "Portugal", flag: "🇵🇹", currencyCode: "EUR", localeIdentifier: "pt_PT"),
        AppRegion(code: "PL", name: "Poland", flag: "🇵🇱", currencyCode: "PLN", localeIdentifier: "pl_PL"),
        AppRegion(code: "US", name: "United States", flag: "🇺🇸", currencyCode: "USD", localeIdentifier: "en_US"),
        AppRegion(code: "CA", name: "Canada", flag: "🇨🇦", currencyCode: "CAD", localeIdentifier: "en_CA"),
        AppRegion(code: "AU", name: "Australia", flag: "🇦🇺", currencyCode: "AUD", localeIdentifier: "en_AU"),
    ]

    static func lookup(_ code: String?) -> AppRegion? {
        guard let code else { return nil }
        return all.first { $0.code.caseInsensitiveCompare(code) == .orderedSame }
    }

    /// Best guess for first launch, from the device locale; falls back to US.
    static var deviceDefault: AppRegion {
        lookup(Locale.current.region?.identifier) ?? all.first { $0.code == "US" }!
    }
}

/// Lightweight, app-wide market context so services (pricing, community queries)
/// can scope by the active currency without threading region through every call.
/// Set once on launch and whenever the user changes region.
enum AppContext {
    nonisolated(unsafe) static var regionCode: String = AppRegion.deviceDefault.code
    nonisolated(unsafe) static var currencyCode: String = AppRegion.deviceDefault.currencyCode

    static func configure(region: AppRegion) {
        regionCode = region.code
        currencyCode = region.currencyCode
        Money.configure(currencyCode: region.currencyCode)
    }
}
