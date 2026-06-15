import XCTest
import SwiftData
import CoreLocation
@testable import GrocerySaver

@MainActor
final class ShoppingListRouterTests: XCTestCase {

    func testCheapestRoutingPicksLowestPerItemAndComputesSavings() async throws {
        let context = try TestSupport.makeContext()
        let fresh = Store(id: .fresh, name: "FreshMart", shortCode: "FM", area: "Riverside")
        let green = Store(id: .green, name: "GreenGrocer", shortCode: "GG", area: "Old Town")
        let stores = [fresh, green]

        let priceService = FakePriceIntelligenceService(comparisons: [
            "Oat Milk 1L": .make(product: "Oat Milk 1L", entries: [(.green, "GreenGrocer", 2.79, false), (.fresh, "FreshMart", 3.59, true)]),
            "Eggs": .make(product: "Eggs", entries: [(.fresh, "FreshMart", 4.79, true), (.green, "GreenGrocer", 5.20, false)]),
        ])

        let items = [
            ShoppingListItem(name: "Oat Milk 1L", quantityLabel: "1 ×", category: "Dairy", estimatedPrice: 3.59),
            ShoppingListItem(name: "Eggs", quantityLabel: "1 ×", category: "Dairy", estimatedPrice: 4.79),
        ]

        let router = ShoppingListRouter(priceService: priceService)
        let result = await router.route(items: items, mode: .cheapest, location: nil, stores: stores, context: context)

        // Cheapest: oat milk @ green (2.79) + eggs @ fresh (4.79) = 7.58
        XCTAssertEqual(result.cheapestTotal, 7.58, accuracy: 0.001)
        // Two different cheapest stores → two groups.
        XCTAssertEqual(result.groups.count, 2)
        // Best single store can't beat the split here, so there are savings.
        XCTAssertGreaterThan(result.savings, 0)
    }

    func testEmptyItemsYieldEmptyResult() async throws {
        let context = try TestSupport.makeContext()
        let router = ShoppingListRouter(priceService: FakePriceIntelligenceService())
        let result = await router.route(items: [], mode: .cheapest, location: nil, stores: [], context: context)
        XCTAssertTrue(result.groups.isEmpty)
        XCTAssertEqual(result.cheapestTotal, 0)
    }
}
