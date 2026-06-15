import XCTest
import SwiftData
@testable import GrocerySaver

@MainActor
final class PriceIntelligenceTests: XCTestCase {
    private let service = OnDevicePriceIntelligenceService()

    private func point(_ context: ModelContext, store: Store, price: Double, currency: String = "GBP",
                       daysAgo: Int = 0, promo: Bool = false) {
        let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now)!
        context.insert(ProductPricePoint(
            productName: "Oat Milk 1L", category: "Dairy", unitLabel: "each",
            store: store, storeNameRaw: store.name, price: price, currencyCode: currency,
            date: date, source: .receipt, isPromotional: promo, isUserPurchase: true))
    }

    func testPromoPriceExcludedFromBaseline() async throws {
        AppContext.currencyCode = "GBP"
        let context = try TestSupport.makeContext()
        let store = Store(id: .fresh, name: "FreshMart", shortCode: "FM", area: "Riverside")
        context.insert(store)
        point(context, store: store, price: 3.59, daysAgo: 1, promo: false) // normal
        point(context, store: store, price: 1.99, daysAgo: 0, promo: true)  // promo — must be ignored

        let comparison = await service.comparison(for: "Oat Milk 1L", location: nil, context: context)
        XCTAssertEqual(comparison?.cheapestPrice ?? 0, 3.59, accuracy: 0.01)
        XCTAssertEqual(comparison?.yourAveragePrice ?? 0, 3.59, accuracy: 0.01)
    }

    func testForeignCurrencyExcluded() async throws {
        AppContext.currencyCode = "GBP"
        let context = try TestSupport.makeContext()
        let store = Store(id: .fresh, name: "FreshMart", shortCode: "FM", area: "Riverside")
        context.insert(store)
        point(context, store: store, price: 3.59, currency: "GBP", daysAgo: 1)
        point(context, store: store, price: 0.99, currency: "EUR", daysAgo: 0) // different market — must not win

        let comparison = await service.comparison(for: "Oat Milk 1L", location: nil, context: context)
        XCTAssertEqual(comparison?.cheapestPrice ?? 0, 3.59, accuracy: 0.01)
    }

    func testStalePriceDeprioritisedVsRecent() async throws {
        AppContext.currencyCode = "GBP"
        let context = try TestSupport.makeContext()
        let store = Store(id: .fresh, name: "FreshMart", shortCode: "FM", area: "Riverside")
        context.insert(store)
        point(context, store: store, price: 2.50, daysAgo: 400) // very old
        point(context, store: store, price: 3.59, daysAgo: 2)   // recent normal

        let comparison = await service.comparison(for: "Oat Milk 1L", location: nil, context: context)
        // Representative price is the recent one, not the stale cheaper one.
        XCTAssertEqual(comparison?.cheapestPrice ?? 0, 3.59, accuracy: 0.01)
    }
}
