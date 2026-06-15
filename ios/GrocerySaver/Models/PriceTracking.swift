import Foundation
import SwiftData

/// Where a price observation came from.
enum PriceSource: String, Codable {
    /// Derived from a line item on a receipt the user scanned.
    case receipt
    /// Entered or corrected by the user directly.
    case manual
    /// Fetched from `PriceIntelligenceService`'s remote provider for a store the user hasn't visited.
    case remote
}

/// A single price observation for a normalized product at a store on a date.
/// The collection of these across products/stores/time is what
/// `PriceIntelligenceService` turns into `ProductComparison`s for the
/// Insights screens and "smart switch" suggestions.
@Model
final class ProductPricePoint {
    var id: UUID
    /// Matches `ReceiptLineItem.normalizedProductName` — the grouping key.
    var productName: String
    var category: String
    /// e.g. "per litre", "per dozen", "per kg".
    var unitLabel: String

    var store: Store?
    /// Store display name captured at observation time, kept even if `store` is later deleted.
    var storeNameRaw: String

    var price: Double
    /// ISO-4217 currency this price is in. Prices are never compared across
    /// currencies (Aldi UK in GBP ≠ Aldi DE in EUR).
    var currencyCode: String
    var date: Date
    var source: PriceSource

    /// True if this looks like a temporary promo/sale/multibuy price. Promo
    /// prices are tracked but excluded from the "normal" price baseline so a
    /// one-off offer doesn't make a store look permanently cheaper.
    var isPromotional: Bool

    /// Short annotation shown in the price list, e.g. "Own brand".
    var note: String?

    /// True if this price is something the user actually paid (drives `yourAvg`/trend).
    var isUserPurchase: Bool

    init(
        id: UUID = UUID(),
        productName: String,
        category: String,
        unitLabel: String,
        store: Store? = nil,
        storeNameRaw: String,
        price: Double,
        currencyCode: String = AppContext.currencyCode,
        date: Date = .now,
        source: PriceSource,
        isPromotional: Bool = false,
        note: String? = nil,
        isUserPurchase: Bool = false
    ) {
        self.id = id
        self.productName = productName
        self.category = category
        self.unitLabel = unitLabel
        self.store = store
        self.storeNameRaw = storeNameRaw
        self.price = price
        self.currencyCode = currencyCode
        self.date = date
        self.source = source
        self.isPromotional = isPromotional
        self.note = note
        self.isUserPurchase = isUserPurchase
    }
}

/// One store's price for a product, ranked within a `ProductComparison`.
struct StorePriceEntry: Identifiable, Hashable {
    var id: StoreID { storeID }
    let storeID: StoreID
    let storeName: String
    let price: Double
    let note: String?
    /// This is the price the user paid most recently (mirrors `you: true` in the prototype).
    let isYou: Bool
    let isCheapest: Bool
}

/// Cross-store comparison for one product, assembled by `PriceIntelligenceService`
/// from `ProductPricePoint` records (and, when configured, the remote price API).
/// Not persisted — recomputed on demand for the Insights screens.
struct ProductComparison: Identifiable {
    var id: String { productName }
    let productName: String
    let category: String
    let unitLabel: String

    /// Average of the user's own recent purchase prices for this product.
    let yourAveragePrice: Double
    /// Sorted cheapest → most expensive.
    let storePrices: [StorePriceEntry]
    /// User's paid price over time, oldest → newest (for the sparkline).
    let trend: [Double]

    var cheapestEntry: StorePriceEntry? { storePrices.first }
    var cheapestPrice: Double? { cheapestEntry?.price }
    var yourEntry: StorePriceEntry? { storePrices.first(where: \.isYou) }

    /// How much the user could save per unit by switching to the cheapest store.
    var potentialSavings: Double {
        guard let cheapest = cheapestPrice else { return 0 }
        return max(0, yourAveragePrice - cheapest)
    }
}

/// A "switch this product to a cheaper store" suggestion surfaced on the Home screen.
struct SmartSwitchSuggestion: Identifiable {
    var id: String { productName }
    let productName: String
    let fromStoreID: StoreID
    let toStoreID: StoreID
    let toStoreName: String
    /// Savings per purchase if the switch is made.
    let savingsPerItem: Double
    /// Human-readable cadence, e.g. "buy weekly", "monthly".
    let frequencyLabel: String
}
