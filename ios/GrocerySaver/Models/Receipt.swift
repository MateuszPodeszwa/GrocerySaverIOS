import Foundation
import SwiftData

/// A scanned, parsed receipt. Created by `ReceiptParsingService` from one or
/// more captured photos, then persisted once the user confirms/saves it on
/// the Scan Result screen.
@Model
final class Receipt {
    var id: UUID
    var store: Store?
    /// Free-text store name as read from the receipt, used until/unless matched to a `Store`.
    var storeNameRaw: String
    var date: Date
    var locationLabel: String
    var latitude: Double?
    var longitude: Double?

    var subtotal: Double
    var tax: Double
    var total: Double

    /// Savings vs. the cheapest known price for these items at the time of scan.
    var estimatedSavings: Double

    /// Average image-quality confidence across all source photos (0...1).
    var ocrConfidence: Double

    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ReceiptLineItem.receipt)
    var lines: [ReceiptLineItem] = []

    /// Original captured photos, kept so a receipt can be re-reviewed. Stored
    /// out-of-line to keep the SwiftData store small.
    @Attribute(.externalStorage)
    var sourceImages: [Data]?

    init(
        id: UUID = UUID(),
        store: Store? = nil,
        storeNameRaw: String,
        date: Date = .now,
        locationLabel: String,
        latitude: Double? = nil,
        longitude: Double? = nil,
        subtotal: Double,
        tax: Double,
        total: Double,
        estimatedSavings: Double = 0,
        ocrConfidence: Double = 1,
        createdAt: Date = .now,
        sourceImages: [Data]? = nil
    ) {
        self.id = id
        self.store = store
        self.storeNameRaw = storeNameRaw
        self.date = date
        self.locationLabel = locationLabel
        self.latitude = latitude
        self.longitude = longitude
        self.subtotal = subtotal
        self.tax = tax
        self.total = total
        self.estimatedSavings = estimatedSavings
        self.ocrConfidence = ocrConfidence
        self.createdAt = createdAt
        self.sourceImages = sourceImages
    }

    var itemCount: Int { lines.count }

    var displayStoreName: String { store?.name ?? storeNameRaw }

    /// Items the parser flagged as low-confidence and not yet confirmed by the user.
    var unresolvedLines: [ReceiptLineItem] { lines.filter { $0.needsReview && !$0.reviewResolved } }
}

/// A single line item on a receipt.
@Model
final class ReceiptLineItem {
    var id: UUID
    var receipt: Receipt?

    /// Confirmed/display name.
    var name: String
    var quantityLabel: String
    var price: Double
    var unitPrice: Double?
    var category: String

    /// 0...1 confidence from OCR + Foundation Models parsing.
    var confidence: Double

    /// True if this line looks like a promo/sale/multibuy price; excluded from
    /// the normal price baseline.
    var isPromotional: Bool

    /// Raw OCR text when confidence is low, e.g. "Basl" before the user confirms "Basil".
    var rawOCRText: String?
    var needsReview: Bool
    var reviewResolved: Bool

    /// Normalized product key used to group this item with the same product
    /// from other receipts/stores for price comparison (`ProductPricePoint.productName`).
    var normalizedProductName: String

    init(
        id: UUID = UUID(),
        receipt: Receipt? = nil,
        name: String,
        quantityLabel: String,
        price: Double,
        unitPrice: Double? = nil,
        category: String,
        confidence: Double = 1,
        isPromotional: Bool = false,
        rawOCRText: String? = nil,
        needsReview: Bool = false,
        reviewResolved: Bool = false,
        normalizedProductName: String? = nil
    ) {
        self.id = id
        self.receipt = receipt
        self.name = name
        self.quantityLabel = quantityLabel
        self.price = price
        self.unitPrice = unitPrice
        self.category = category
        self.confidence = confidence
        self.isPromotional = isPromotional
        self.rawOCRText = rawOCRText
        self.needsReview = needsReview
        self.reviewResolved = reviewResolved
        self.normalizedProductName = normalizedProductName ?? name
    }
}

/// Common categories used for color tags and spend breakdowns. Free-form
/// strings are still accepted — this just gives Sage/Vision a closed set to
/// prefer when classifying items.
enum ProductCategory: String, CaseIterable, Codable {
    case produce = "Produce"
    case dairy = "Dairy"
    case meat = "Meat"
    case bakery = "Bakery"
    case pantry = "Pantry"
    case household = "Household"
    case other = "Other"
}
