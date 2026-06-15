import Foundation
import CoreLocation

/// Converts a scanned `Receipt` into anonymised `PriceObservation`s for the
/// community pool, and is the *only* type permitted to do so.
///
/// Privacy guarantees enforced here (GDPR data-minimisation, Art. 5(1)(c)):
/// - drops anything resembling loyalty-card numbers, payment-card fragments,
///   member ids, phone numbers, or emails;
/// - never copies receipt totals/tax, the receipt image, or user identity;
/// - rounds the store coordinate to ~110 m so a precise location can't be derived;
/// - skips unresolved low-confidence items so noisy/incorrect data isn't shared.
struct ReceiptSanitizer {
    /// Decimal places kept on coordinates. 3 dp ≈ 110 m at the equator.
    var coordinatePrecision = 3

    /// Builds anonymised observations from a receipt. Returns `[]` if the receipt
    /// has no usable location (we never contribute un-located prices).
    func observations(
        from receipt: Receipt,
        regionCode: String,
        currencyCode: String,
        now: Date = .now
    ) -> [PriceObservation] {
        guard let coordinate = storeCoordinate(for: receipt) else { return [] }
        let lat = round(coordinate.latitude)
        let lon = round(coordinate.longitude)
        let storeKey = receipt.store?.id ?? Self.derivedStoreKey(name: receipt.displayStoreName, lat: lat, lon: lon)

        return receipt.lines.compactMap { line in
            guard isContributable(line) else { return nil }
            return PriceObservation(
                id: UUID(),
                productName: line.normalizedProductName,
                category: line.category,
                unitLabel: line.quantityLabel,
                storeName: receipt.displayStoreName,
                storeKey: storeKey,
                latitude: lat,
                longitude: lon,
                regionCode: regionCode,
                price: line.price,
                currencyCode: currencyCode,
                isPromotional: line.isPromotional || PromotionDetector.isPromotional(name: line.name, rawText: line.rawOCRText),
                purchaseDate: receipt.date,
                contributedAt: now
            )
        }
    }

    /// A defensive check: true if the text looks like it carries personal data
    /// and must never be shared. Exposed for unit testing.
    func containsSensitiveText(_ text: String) -> Bool {
        let lower = text.lowercased()
        if Self.sensitiveKeywords.contains(where: lower.contains) { return true }
        return Self.sensitivePatterns.contains { regex in
            regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
        }
    }

    // MARK: - Private

    private func isContributable(_ line: ReceiptLineItem) -> Bool {
        guard line.price > 0 else { return false }
        guard !(line.needsReview && !line.reviewResolved) else { return false }
        guard !containsSensitiveText(line.name) else { return false }
        if let raw = line.rawOCRText, containsSensitiveText(raw) { return false }
        return true
    }

    private func storeCoordinate(for receipt: Receipt) -> CLLocationCoordinate2D? {
        if let storeCoordinate = receipt.store?.coordinate { return storeCoordinate }
        guard let lat = receipt.latitude, let lon = receipt.longitude else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    private func round(_ value: Double) -> Double {
        let factor = pow(10.0, Double(coordinatePrecision))
        return (value * factor).rounded() / factor
    }

    private static func derivedStoreKey(name: String, lat: Double, lon: Double) -> String {
        // Deterministic, store-scoped (not user-scoped): same store → same key.
        "\(name.lowercased())@\(lat),\(lon)"
    }

    private static let sensitiveKeywords: [String] = [
        "loyalty", "member", "membership", "points", "reward", "rewards",
        "card ending", "card #", "card no", "acct", "account", "auth code",
        "visa", "mastercard", "amex", "debit", "credit", "iban", "paypal",
        "cashier", "operator", "clerk",
    ]

    /// Card fragments ("xxxx 1234" / "**** 5678"), long digit runs (account/phone),
    /// and emails.
    private static let sensitivePatterns: [NSRegularExpression] = [
        try! NSRegularExpression(pattern: #"(?:x|\*){2,}\s*\d{2,4}"#, options: .caseInsensitive),
        try! NSRegularExpression(pattern: #"\b\d{6,}\b"#),
        try! NSRegularExpression(pattern: #"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"#, options: .caseInsensitive),
    ]
}
