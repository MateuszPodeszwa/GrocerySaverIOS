import Foundation
import SwiftData
import CoreLocation
@testable import GrocerySaver

/// An in-memory SwiftData context for tests that need one.
@MainActor
enum TestSupport {
    static func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: PersistenceController.schema, configurations: configuration)
        return ModelContext(container)
    }
}

/// A deterministic `PriceIntelligenceService` for testing the routing/UI logic
/// without SwiftData or the network (Test Double).
struct FakePriceIntelligenceService: PriceIntelligenceService {
    /// productName → comparison to return.
    var comparisons: [String: ProductComparison] = [:]

    func comparison(for productName: String, location: CLLocation?, context: ModelContext) async -> ProductComparison? {
        comparisons[productName]
    }
    func trackedComparisons(context: ModelContext) async -> [ProductComparison] {
        Array(comparisons.values)
    }
    func smartSwitches(limit: Int, context: ModelContext) async -> [SmartSwitchSuggestion] { [] }
    func recordPurchase(productName: String, category: String, unitLabel: String, store: Store?, storeNameRaw: String, price: Double, date: Date, isPromotional: Bool, context: ModelContext) {}
}

extension ProductComparison {
    /// Convenience for building a comparison in tests.
    static func make(product: String, entries: [(id: StoreID, name: String, price: Double, you: Bool)]) -> ProductComparison {
        let sorted = entries.sorted { $0.price < $1.price }
        let minPrice = sorted.first?.price ?? 0
        let storePrices = sorted.map {
            StorePriceEntry(storeID: $0.id, storeName: $0.name, price: $0.price, note: nil, isYou: $0.you, isCheapest: $0.price == minPrice)
        }
        let your = entries.first { $0.you }?.price ?? minPrice
        return ProductComparison(productName: product, category: "Pantry", unitLabel: "each", yourAveragePrice: your, storePrices: storePrices, trend: [your])
    }
}
