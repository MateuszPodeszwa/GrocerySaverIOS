import Foundation
import SwiftData

/// An item on the user's shopping list, optionally routed to the store where
/// it's cheapest. Built manually, from a recipe (Sage), or from a "smart switch".
@Model
final class ShoppingListItem {
    var id: UUID
    var name: String
    var quantityLabel: String

    /// Matches `ReceiptLineItem.normalizedProductName` / `ProductPricePoint.productName`
    /// so the cheapest-store routing can look up `ProductComparison`.
    var normalizedProductName: String
    var category: String

    /// Estimated price at `assignedStore` (or best-known price if unassigned).
    var estimatedPrice: Double

    /// Store this item is routed to in "cheapest · N stops" mode.
    var assignedStore: Store?
    var assignedStoreNameRaw: String?

    var isDone: Bool
    var createdAt: Date

    /// Set when Sage added this item (e.g. from a recipe), so the UI can show
    /// a "Just added by Sage" banner for recently-added groups.
    var addedBySage: Bool

    init(
        id: UUID = UUID(),
        name: String,
        quantityLabel: String,
        normalizedProductName: String? = nil,
        category: String,
        estimatedPrice: Double,
        assignedStore: Store? = nil,
        assignedStoreNameRaw: String? = nil,
        isDone: Bool = false,
        createdAt: Date = .now,
        addedBySage: Bool = false
    ) {
        self.id = id
        self.name = name
        self.quantityLabel = quantityLabel
        self.normalizedProductName = normalizedProductName ?? name
        self.category = category
        self.estimatedPrice = estimatedPrice
        self.assignedStore = assignedStore
        self.assignedStoreNameRaw = assignedStoreNameRaw
        self.isDone = isDone
        self.createdAt = createdAt
        self.addedBySage = addedBySage
    }
}

/// "Cheapest · N stops" splits the list across stores; "One store" prices
/// everything as if bought at a single chosen store.
enum ShoppingListRoutingMode: String, CaseIterable {
    case cheapest
    case singleStore

    var label: String {
        switch self {
        case .cheapest: return "Cheapest"
        case .singleStore: return "One store"
        }
    }
}

/// Items grouped by store for display, with running totals. Transient —
/// computed from `ShoppingListItem`s by the shopping list view model.
struct ShoppingListGroup: Identifiable {
    var id: StoreID { storeID }
    let storeID: StoreID
    let storeName: String
    var items: [ShoppingListItem]

    var subtotal: Double { items.reduce(0) { $0 + $1.estimatedPrice } }
    var doneCount: Int { items.filter(\.isDone).count }
    var isComplete: Bool { !items.isEmpty && doneCount == items.count }
}
