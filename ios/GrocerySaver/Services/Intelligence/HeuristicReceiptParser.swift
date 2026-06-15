import Foundation

/// Regex-based receipt parser used when Apple Intelligence isn't available on
/// the device. It can't clean up garbled product names the way the Foundation
/// Model does, but it reliably extracts line items and totals from typical
/// receipt layouts, so the scan flow still produces a usable, editable receipt.
struct HeuristicReceiptParser: ReceiptTextParsing {
    var isAvailable: Bool { true }

    func parse(ocrText: String) async throws -> ParsedReceipt {
        let lines = ocrText
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var storeName = ""
        var subtotal = 0.0, tax = 0.0, total = 0.0
        var items: [ParsedLineItem] = []

        for (index, line) in lines.enumerated() {
            // The store name is usually the first non-numeric header line.
            if storeName.isEmpty, index < 3, Self.trailingPrice(in: line) == nil,
               line.rangeOfCharacter(from: .letters) != nil {
                storeName = line
                continue
            }

            let lower = line.lowercased()
            guard let price = Self.trailingPrice(in: line) else { continue }

            if lower.contains("subtotal") { subtotal = price; continue }
            if lower.contains("tax") || lower.contains("vat") { tax = price; continue }
            if lower.contains("total") || lower.contains("balance") || lower.contains("amount due") {
                total = max(total, price); continue
            }
            // Skip tender/change lines so they don't become "items".
            if Self.ignoredKeywords.contains(where: lower.contains) { continue }

            let name = Self.stripPrice(from: line)
            guard name.count >= 2 else { continue }
            items.append(ParsedLineItem(
                name: name,
                quantityLabel: Self.quantity(in: name) ?? "1 ×",
                price: price,
                category: ProductCategory.other.rawValue,
                lowConfidence: true,
                isPromotional: PromotionDetector.isPromotional(name: line),
                rawOCRText: name
            ))
        }

        if total == 0 { total = subtotal + tax }
        if subtotal == 0 { subtotal = max(0, total - tax) }
        return ParsedReceipt(storeName: storeName, subtotal: subtotal, tax: tax, total: total, items: items)
    }

    // MARK: - Parsing helpers

    private static let ignoredKeywords = ["cash", "change", "card", "visa", "mastercard", "debit", "tender", "loyalty", "points", "thank"]

    /// Matches a price at the end of a line, e.g. "$3.49", "3.49", "-1.20".
    private static let priceRegex = try! NSRegularExpression(pattern: #"-?\$?\d+[.,]\d{2}\s*$"#)
    private static let quantityRegex = try! NSRegularExpression(pattern: #"\b(\d+(?:[.,]\d+)?)\s*(x|×|kg|g|l|ml|lb|oz)\b"#, options: .caseInsensitive)

    private static func trailingPrice(in line: String) -> Double? {
        guard let match = firstMatch(priceRegex, in: line) else { return nil }
        let token = (line as NSString).substring(with: match.range)
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespaces)
        return Double(token).map(abs)
    }

    private static func stripPrice(from line: String) -> String {
        guard let match = firstMatch(priceRegex, in: line) else { return line }
        return (line as NSString)
            .replacingCharacters(in: match.range, with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: " .-•·"))
    }

    private static func quantity(in text: String) -> String? {
        guard let match = firstMatch(quantityRegex, in: text) else { return nil }
        return (text as NSString).substring(with: match.range)
    }

    private static func firstMatch(_ regex: NSRegularExpression, in text: String) -> NSTextCheckingResult? {
        regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
    }
}
