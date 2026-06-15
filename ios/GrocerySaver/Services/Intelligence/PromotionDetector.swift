import Foundation

/// Heuristic detector for promotional / sale / multibuy prices on a receipt
/// line. Promo prices are temporary, so the pricing engine must keep them out of
/// the "normal" baseline — otherwise a one-week offer would make a store look
/// permanently cheaper and mislead the comparison.
///
/// Used by the heuristic parser and as a safety net in `ReceiptSanitizer`; the
/// on-device/cloud AI parsers also classify promos directly.
enum PromotionDetector {
    private static let keywords: [String] = [
        "promo", "offer", "sale", "reduced", "discount", "deal", "save ",
        "was ", "now ", "rrp", "bogof", "multibuy", "multi-buy", "clearance",
        "2 for", "3 for", "x for", "% off", "off)", "yellow sticker",
        // loyalty-linked offer markers (common in UK/EU)
        "clubcard", "nectar", "vip price", "member price", "with card",
    ]

    static func isPromotional(name: String, rawText: String? = nil) -> Bool {
        let haystack = (name + " " + (rawText ?? "")).lowercased()
        return keywords.contains { haystack.contains($0) }
    }
}
