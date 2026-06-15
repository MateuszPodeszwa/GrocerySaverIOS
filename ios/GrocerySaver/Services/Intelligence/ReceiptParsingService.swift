import Foundation
import FoundationModels

/// Structured receipt extracted from OCR text by the on-device Foundation Model.
@Generable
struct ParsedReceipt {
    @Guide(description: "The store name as printed on the receipt, e.g. 'FreshMart'. Empty string if unreadable.")
    var storeName: String

    @Guide(description: "Subtotal before tax, in dollars.")
    var subtotal: Double

    @Guide(description: "Sales tax amount, in dollars.")
    var tax: Double

    @Guide(description: "Final total charged, in dollars.")
    var total: Double

    @Guide(description: "Every purchased line item on this receipt, in the order printed.")
    var items: [ParsedLineItem]
}

@Generable
struct ParsedLineItem {
    @Guide(description: "Product name, cleaned up from OCR (fix obvious typos/abbreviations where confident).")
    var name: String

    @Guide(description: "Quantity as printed, e.g. '2 ×', '1.2 kg', '500 g'. Use '1 ×' if not specified.")
    var quantityLabel: String

    @Guide(description: "Price paid for this line, in dollars.")
    var price: Double

    @Guide(description: "Category — one of: Produce, Dairy, Meat, Bakery, Pantry, Household, Other.")
    var category: String

    @Guide(description: "True if the OCR text for this item's name looked garbled and you had to guess the product.")
    var lowConfidence: Bool

    @Guide(description: "True if this is a promotional/sale/multibuy price (e.g. 'offer', '2 for £3', 'was/now', loyalty-card price) rather than the regular shelf price.")
    var isPromotional: Bool

    @Guide(description: "The raw, possibly-garbled OCR text for the item name. Empty string if it matches `name` exactly.")
    var rawOCRText: String
}

/// Abstracts "OCR text → structured receipt" so the scan pipeline can swap
/// between the on-device Foundation Model and a heuristic fallback (Strategy/DIP),
/// and so it can be unit-tested without Apple Intelligence.
protocol ReceiptTextParsing {
    /// Whether this parser can run on the current device right now.
    var isAvailable: Bool { get }
    func parse(ocrText: String) async throws -> ParsedReceipt
}

/// Turns OCR'd receipt text into a `ParsedReceipt` using the on-device
/// Foundation Model (Apple Intelligence). Requires a device/Simulator with
/// Apple Intelligence enabled; `isAvailable` reflects that at runtime.
struct ReceiptParsingService: ReceiptTextParsing {
    enum ParsingError: Error {
        case modelUnavailable
    }

    var isAvailable: Bool {
        switch SystemLanguageModel.default.availability {
        case .available: return true
        case .unavailable: return false
        }
    }

    func parse(ocrText: String) async throws -> ParsedReceipt {
        guard isAvailable else { throw ParsingError.modelUnavailable }

        let session = LanguageModelSession(
            instructions: Instructions {
                """
                You are a receipt-parsing assistant for a grocery savings app. \
                Given raw OCR text from a grocery store receipt, extract the \
                store name, subtotal, tax, total, and every purchased line \
                item with its quantity, price, and category.

                OCR text can contain misread characters, extra whitespace, \
                loyalty/coupon lines, and barcodes — ignore anything that \
                isn't a purchased item or one of the totals. If a product \
                name looks garbled, make your best guess at the real product, \
                set lowConfidence to true, and preserve the original OCR text \
                in rawOCRText.
                """
            }
        )

        let prompt = "Receipt OCR text:\n\(ocrText)"
        let response = try await session.respond(to: prompt, generating: ParsedReceipt.self)
        return response.content
    }
}

// MARK: - Mapping into persisted models

extension ParsedReceipt {
    /// Builds a `Receipt` (with its `lines`) ready for `ModelContext.insert`.
    /// `estimatedSavings` is left at 0 — it's filled in once `PriceIntelligenceService`
    /// has compared the new line items against price history.
    func makeReceipt(
        store: Store?,
        locationLabel: String,
        latitude: Double?,
        longitude: Double?,
        ocrConfidence: Double,
        sourceImages: [Data]?
    ) -> Receipt {
        let receipt = Receipt(
            store: store,
            storeNameRaw: storeName.isEmpty ? (store?.name ?? "Unknown Store") : storeName,
            locationLabel: locationLabel,
            latitude: latitude,
            longitude: longitude,
            subtotal: subtotal,
            tax: tax,
            total: total,
            ocrConfidence: ocrConfidence,
            sourceImages: sourceImages
        )
        receipt.lines = items.map { $0.makeLineItem() }
        return receipt
    }
}

extension ParsedLineItem {
    func makeLineItem() -> ReceiptLineItem {
        let category = ProductCategory(rawValue: category)?.rawValue ?? ProductCategory.other.rawValue
        // Trust the model's promo flag, with the keyword detector as a safety net.
        let promo = isPromotional || PromotionDetector.isPromotional(name: name, rawText: rawOCRText)
        return ReceiptLineItem(
            name: name,
            quantityLabel: quantityLabel.isEmpty ? "1 ×" : quantityLabel,
            price: price,
            category: category,
            confidence: lowConfidence ? 0.6 : 0.97,
            isPromotional: promo,
            rawOCRText: rawOCRText.isEmpty ? nil : rawOCRText,
            needsReview: lowConfidence,
            reviewResolved: false
        )
    }
}
