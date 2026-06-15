import Foundation
import SwiftData
import CoreLocation

/// One list item resolved to a concrete store and price for the chosen routing mode.
struct RoutedItem: Identifiable {
    var id: UUID { item.id }
    let item: ShoppingListItem
    let storeID: StoreID
    let storeName: String
    let price: Double
}

/// List items grouped under the store they're routed to, with a subtotal.
struct RoutedGroup: Identifiable {
    var id: StoreID { storeID }
    let storeID: StoreID
    let storeName: String
    let area: String?
    var items: [RoutedItem]
    var subtotal: Double { items.reduce(0) { $0 + $1.price } }
}

/// The full routed list plus the savings of splitting vs. a single store.
struct RouteResult {
    var groups: [RoutedGroup]
    var cheapestTotal: Double
    var singleStoreTotal: Double
    var singleStoreName: String?
    var savings: Double { max(0, singleStoreTotal - cheapestTotal) }

    static let empty = RouteResult(groups: [], cheapestTotal: 0, singleStoreTotal: 0, singleStoreName: nil)
}

/// Computes cheapest-split and single-store routings for the shopping list from
/// real `ProductPricePoint` history (via `PriceIntelligenceService`). Pure with
/// respect to the data model — it never mutates items, just produces a view of them.
struct ShoppingListRouter {
    let priceService: PriceIntelligenceService

    /// `@MainActor` because it reads prices through the main-actor-isolated
    /// `PriceIntelligenceService` (which touches SwiftData).
    @MainActor
    func route(
        items: [ShoppingListItem],
        mode: ShoppingListRoutingMode,
        location: CLLocation?,
        stores: [Store],
        context: ModelContext
    ) async -> RouteResult {
        guard !items.isEmpty else { return .empty }
        let lookup = StoreLookup(stores)

        // Build a price-by-store matrix for each distinct product.
        var quotes: [UUID: [StorePriceEntry]] = [:]
        for item in items {
            let comparison = await priceService.comparison(for: item.normalizedProductName, location: location, context: context)
            quotes[item.id] = comparison?.storePrices ?? []
        }

        let cheapest = cheapestRouting(items: items, quotes: quotes, lookup: lookup)
        let cheapestTotal = cheapest.reduce(0) { $0 + $1.price }
        let (singleStoreTotal, singleStoreID) = bestSingleStore(items: items, quotes: quotes, cheapest: cheapest)

        let routed: [RoutedItem]
        switch mode {
        case .cheapest:
            routed = cheapest
        case .singleStore:
            routed = singleStoreRouting(items: items, quotes: quotes, storeID: singleStoreID, cheapest: cheapest, lookup: lookup)
        }

        return RouteResult(
            groups: group(routed, lookup: lookup),
            cheapestTotal: cheapestTotal,
            singleStoreTotal: singleStoreTotal,
            singleStoreName: singleStoreID.flatMap { lookup[$0]?.name }
        )
    }

    // MARK: - Routings

    /// Each item at its cheapest store (falling back to its stored assignment).
    private func cheapestRouting(items: [ShoppingListItem], quotes: [UUID: [StorePriceEntry]], lookup: StoreLookup) -> [RoutedItem] {
        items.map { item in
            if let best = quotes[item.id]?.min(by: { $0.price < $1.price }) {
                return RoutedItem(item: item, storeID: best.storeID, storeName: best.storeName, price: best.price)
            }
            let storeID = item.assignedStore?.id ?? item.assignedStoreNameRaw ?? "unknown"
            let storeName = item.assignedStore?.name ?? item.assignedStoreNameRaw ?? "Best price"
            return RoutedItem(item: item, storeID: storeID, storeName: storeName, price: item.estimatedPrice)
        }
    }

    /// The store that minimizes total cost if everything is bought in one trip.
    private func bestSingleStore(items: [ShoppingListItem], quotes: [UUID: [StorePriceEntry]], cheapest: [RoutedItem]) -> (total: Double, storeID: StoreID?) {
        let candidateIDs = Set(quotes.values.flatMap { $0.map(\.storeID) })
        guard !candidateIDs.isEmpty else {
            return (cheapest.reduce(0) { $0 + $1.price }, nil)
        }
        let cheapestByID = Dictionary(uniqueKeysWithValues: cheapest.map { ($0.item.id, $0.price) })

        var best: (total: Double, storeID: StoreID?) = (.infinity, nil)
        for storeID in candidateIDs {
            let total = items.reduce(0.0) { sum, item in
                let atStore = quotes[item.id]?.first { $0.storeID == storeID }?.price
                return sum + (atStore ?? cheapestByID[item.id] ?? item.estimatedPrice)
            }
            if total < best.total { best = (total, storeID) }
        }
        return best
    }

    /// Every item priced at the chosen single store (cheapest fallback if unstocked).
    private func singleStoreRouting(items: [ShoppingListItem], quotes: [UUID: [StorePriceEntry]], storeID: StoreID?, cheapest: [RoutedItem], lookup: StoreLookup) -> [RoutedItem] {
        guard let storeID else { return cheapest }
        let storeName = lookup[storeID]?.name ?? "One store"
        let cheapestByID = Dictionary(uniqueKeysWithValues: cheapest.map { ($0.item.id, $0.price) })
        return items.map { item in
            let price = quotes[item.id]?.first { $0.storeID == storeID }?.price ?? cheapestByID[item.id] ?? item.estimatedPrice
            return RoutedItem(item: item, storeID: storeID, storeName: storeName, price: price)
        }
    }

    private func group(_ routed: [RoutedItem], lookup: StoreLookup) -> [RoutedGroup] {
        Dictionary(grouping: routed, by: \.storeID)
            .map { storeID, items in
                RoutedGroup(storeID: storeID, storeName: items.first?.storeName ?? "Store", area: lookup[storeID]?.area, items: items)
            }
            .sorted { $0.subtotal > $1.subtotal }
    }
}
