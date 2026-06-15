import Foundation

/// Currency formatting helper — mirrors `money()` in data.jsx, but currency-aware.
///
/// The active currency follows the user's chosen `AppRegion` (set at launch and
/// when they change region). This is critical: the app spans markets with
/// different currencies (GBP, EUR, USD…), so a hardcoded `$` would be wrong for
/// most users. Per-currency `NumberFormatter`s are cached.
enum Money {
    /// Active ISO-4217 currency code, defaulting to the device's. Set from the
    /// user's region. `nonisolated(unsafe)` because it's a simple app-wide value
    /// mutated only on the main actor.
    nonisolated(unsafe) static var currencyCode: String = Locale.current.currency?.identifier ?? "USD"

    nonisolated(unsafe) private static var formatters: [String: NumberFormatter] = [:]

    private static func formatter(for code: String) -> NumberFormatter {
        if let cached = formatters[code] { return cached }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        // Use a locale that naturally renders this currency's symbol/placement.
        formatter.locale = AppRegion.all.first { $0.currencyCode == code }?.locale ?? Locale.current
        formatters[code] = formatter
        return formatter
    }

    /// Sets the active currency (call when the region changes).
    static func configure(currencyCode code: String) {
        currencyCode = code
    }

    /// Formats like "£3.59" / "€3,59" / "$3.59", honouring the active or given currency.
    static func string(_ amount: Double, currencyCode code: String? = nil) -> String {
        let formatter = formatter(for: code ?? currencyCode)
        let symbol = formatter.string(from: NSNumber(value: abs(amount))) ?? ""
        return amount < 0 ? "-" + symbol : symbol
    }

    /// Formats like "−£1.20" using a true minus sign, for "you save" callouts.
    static func signedSavings(_ amount: Double, currencyCode code: String? = nil) -> String {
        let formatter = formatter(for: code ?? currencyCode)
        return "\u{2212}" + (formatter.string(from: NSNumber(value: abs(amount))) ?? "")
    }
}
