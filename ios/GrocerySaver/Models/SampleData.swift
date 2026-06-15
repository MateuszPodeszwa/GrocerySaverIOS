import Foundation
import SwiftData

/// Seed content matching the design prototype's `data.jsx` — 5 stores, a
/// week's worth of receipts, price-comparison history for the tracked
/// products, a starter shopping list, and the gamification profile.
///
/// `PersistenceController` inserts this once on first launch. From then on
/// it flows through the exact same stats/comparison/routing code as data
/// produced by real scans — only the starting dataset is canned.
enum SampleData {
    @MainActor
    static func populate(_ context: ModelContext) {
        let stores = makeStores()
        stores.forEach { context.insert($0) }

        for receipt in makeReceipts(stores: stores) {
            context.insert(receipt)
            for line in receipt.lines { context.insert(line) }
        }

        for point in makePricePoints(stores: stores) {
            context.insert(point)
        }

        for item in makeShoppingList(stores: stores) {
            context.insert(item)
        }

        context.insert(makeProfile())
    }

    // MARK: - Dates

    private static func daysAgo(_ days: Int, hour: Int, minute: Int) -> Date {
        let calendar = Calendar.current
        let base = calendar.date(byAdding: .day, value: -days, to: .now) ?? .now
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: base) ?? base
    }

    // MARK: - Stores

    private static func makeStores() -> [Store] {
        [
            Store(id: "fresh", name: "FreshMart", shortCode: "FM", area: "Riverside",
                  addressLine: "210 Riverside Ave", latitude: 37.7849, longitude: -122.4094),
            Store(id: "green", name: "GreenGrocer", shortCode: "GG", area: "Old Town",
                  addressLine: "Old Town Market", latitude: 37.7720, longitude: -122.4180),
            Store(id: "valu", name: "ValuMart", shortCode: "VM", area: "Eastgate",
                  addressLine: "Eastgate Plaza", latitude: 37.7700, longitude: -122.3950),
            Store(id: "corner", name: "Corner Co-op", shortCode: "CC", area: "Maple St",
                  addressLine: "Maple St 14", latitude: 37.7800, longitude: -122.4250),
            Store(id: "bulk", name: "Bulk Barn", shortCode: "BB", area: "Westfield",
                  addressLine: nil, latitude: 37.7600, longitude: -122.4350),
        ]
    }

    private static func store(_ id: StoreID, in stores: [Store]) -> Store {
        stores.first { $0.id == id }!
    }

    // MARK: - Receipts

    private static func makeReceipts(stores: [Store]) -> [Receipt] {
        let fresh = store("fresh", in: stores)
        let green = store("green", in: stores)
        let valu = store("valu", in: stores)
        let corner = store("corner", in: stores)

        let r1 = Receipt(
            store: fresh, storeNameRaw: fresh.name,
            date: daysAgo(0, hour: 18, minute: 12),
            locationLabel: "210 Riverside Ave",
            latitude: fresh.latitude, longitude: fresh.longitude,
            subtotal: 36.92, tax: 1.82, total: 38.74,
            estimatedSavings: 4.20, ocrConfidence: 0.94
        )
        r1.lines = [
            ReceiptLineItem(name: "Organic Bananas", quantityLabel: "1.2 kg", price: 2.39, category: "Produce"),
            ReceiptLineItem(name: "Oat Milk 1L", quantityLabel: "2 ×", price: 7.18, unitPrice: 3.59, category: "Dairy"),
            ReceiptLineItem(name: "Free-range Eggs", quantityLabel: "12 ct", price: 5.49, category: "Dairy",
                            normalizedProductName: "Free-range Eggs 12ct"),
            ReceiptLineItem(name: "Cherry Tomatoes", quantityLabel: "500 g", price: 3.99, category: "Produce"),
            ReceiptLineItem(name: "Sourdough Loaf", quantityLabel: "1 ×", price: 4.25, category: "Bakery"),
            ReceiptLineItem(name: "Chicken Breast", quantityLabel: "0.8 kg", price: 9.60, category: "Meat"),
            ReceiptLineItem(name: "Olive Oil 500ml", quantityLabel: "1 ×", price: 6.49, category: "Pantry"),
            ReceiptLineItem(name: "Basil", quantityLabel: "1 ×", price: 2.49, category: "Produce",
                            confidence: 0.62, rawOCRText: "Basl", needsReview: true, reviewResolved: true),
            ReceiptLineItem(name: "Sea Salt", quantityLabel: "1 ×", price: 1.86, category: "Pantry",
                            confidence: 0.68, rawOCRText: "Sea Sait", needsReview: true, reviewResolved: true),
        ]

        let r2 = Receipt(
            store: green, storeNameRaw: green.name,
            date: daysAgo(3, hour: 17, minute: 40),
            locationLabel: "Old Town Market",
            latitude: green.latitude, longitude: green.longitude,
            subtotal: 22.96, tax: 1.14, total: 24.10,
            estimatedSavings: 1.65, ocrConfidence: 0.97
        )
        r2.lines = [
            ReceiptLineItem(name: "Greek Yogurt 500g", quantityLabel: "1 ×", price: 4.49, category: "Dairy"),
            ReceiptLineItem(name: "Spinach 200g", quantityLabel: "1 ×", price: 2.99, category: "Produce"),
            ReceiptLineItem(name: "Whole Wheat Bread", quantityLabel: "1 ×", price: 3.79, category: "Bakery"),
            ReceiptLineItem(name: "Bell Peppers", quantityLabel: "600 g", price: 3.49, category: "Produce"),
            ReceiptLineItem(name: "Cheddar Cheese 200g", quantityLabel: "1 ×", price: 4.99, category: "Dairy"),
            ReceiptLineItem(name: "Pasta 500g", quantityLabel: "1 ×", price: 3.21, category: "Pantry"),
        ]

        let r3 = Receipt(
            store: valu, storeNameRaw: valu.name,
            date: daysAgo(7, hour: 13, minute: 5),
            locationLabel: "Eastgate Plaza",
            latitude: valu.latitude, longitude: valu.longitude,
            subtotal: 58.97, tax: 2.95, total: 61.92,
            estimatedSavings: 7.80, ocrConfidence: 0.96
        )
        r3.lines = [
            ReceiptLineItem(name: "Ground Beef 1kg", quantityLabel: "1 ×", price: 8.99, category: "Meat"),
            ReceiptLineItem(name: "Chicken Thighs 1kg", quantityLabel: "1 ×", price: 6.49, category: "Meat"),
            ReceiptLineItem(name: "Milk 2L", quantityLabel: "1 ×", price: 3.49, category: "Dairy"),
            ReceiptLineItem(name: "Eggs 12ct", quantityLabel: "1 ×", price: 4.79, category: "Dairy"),
            ReceiptLineItem(name: "Bananas 1kg", quantityLabel: "1 ×", price: 1.99, category: "Produce"),
            ReceiptLineItem(name: "Apples 1kg", quantityLabel: "1 ×", price: 2.99, category: "Produce"),
            ReceiptLineItem(name: "Carrots 1kg", quantityLabel: "1 ×", price: 1.49, category: "Produce"),
            ReceiptLineItem(name: "Onions 1kg", quantityLabel: "1 ×", price: 1.29, category: "Produce"),
            ReceiptLineItem(name: "Rice 2kg", quantityLabel: "1 ×", price: 4.99, category: "Pantry"),
            ReceiptLineItem(name: "Canned Beans", quantityLabel: "1 ×", price: 1.19, category: "Pantry"),
            ReceiptLineItem(name: "Pasta Sauce", quantityLabel: "1 ×", price: 2.49, category: "Pantry"),
            ReceiptLineItem(name: "Paper Towels", quantityLabel: "1 ×", price: 5.99, category: "Household"),
            ReceiptLineItem(name: "Dish Soap", quantityLabel: "1 ×", price: 2.79, category: "Household"),
            ReceiptLineItem(name: "Cereal", quantityLabel: "1 ×", price: 10.00, category: "Pantry"),
        ]

        let r4 = Receipt(
            store: corner, storeNameRaw: corner.name,
            date: daysAgo(11, hour: 8, minute: 22),
            locationLabel: "Maple St 14",
            latitude: corner.latitude, longitude: corner.longitude,
            subtotal: 11.81, tax: 0.59, total: 12.40,
            estimatedSavings: 0.40, ocrConfidence: 0.99
        )
        r4.lines = [
            ReceiptLineItem(name: "Croissants 2-pack", quantityLabel: "1 ×", price: 4.99, category: "Bakery"),
            ReceiptLineItem(name: "Orange Juice 1L", quantityLabel: "1 ×", price: 3.89, category: "Other"),
            ReceiptLineItem(name: "Granola Bars 6-pack", quantityLabel: "1 ×", price: 2.93, category: "Pantry"),
        ]

        let r5 = Receipt(
            store: fresh, storeNameRaw: fresh.name,
            date: daysAgo(15, hour: 18, minute: 55),
            locationLabel: "210 Riverside Ave",
            latitude: fresh.latitude, longitude: fresh.longitude,
            subtotal: 42.08, tax: 2.10, total: 44.18,
            estimatedSavings: 5.10, ocrConfidence: 0.95
        )
        r5.lines = [
            ReceiptLineItem(name: "Salmon Fillet 400g", quantityLabel: "1 ×", price: 9.99, category: "Meat"),
            ReceiptLineItem(name: "Broccoli 500g", quantityLabel: "1 ×", price: 2.49, category: "Produce"),
            ReceiptLineItem(name: "Sweet Potatoes 1kg", quantityLabel: "1 ×", price: 2.29, category: "Produce"),
            ReceiptLineItem(name: "Greek Yogurt 1kg", quantityLabel: "1 ×", price: 5.99, category: "Dairy"),
            ReceiptLineItem(name: "Butter 250g", quantityLabel: "1 ×", price: 3.49, category: "Dairy"),
            ReceiptLineItem(name: "Whole Grain Bread", quantityLabel: "1 ×", price: 3.99, category: "Bakery"),
            ReceiptLineItem(name: "Brown Rice 1kg", quantityLabel: "1 ×", price: 2.99, category: "Pantry"),
            ReceiptLineItem(name: "Black Beans Can", quantityLabel: "1 ×", price: 1.29, category: "Pantry"),
            ReceiptLineItem(name: "Bananas 1kg", quantityLabel: "1 ×", price: 1.99, category: "Produce"),
            ReceiptLineItem(name: "Almond Butter", quantityLabel: "1 ×", price: 6.49, category: "Pantry"),
            ReceiptLineItem(name: "Paper Towels", quantityLabel: "1 ×", price: 1.08, category: "Household"),
        ]

        return [r1, r2, r3, r4, r5]
    }

    // MARK: - Price comparison history

    /// 7 user-paid price points spaced ~weekly, oldest → newest, ending today.
    private static func trend(
        product: String, category: String, unit: String,
        store: Store, values: [Double]
    ) -> [ProductPricePoint] {
        let offsets = [42, 35, 28, 21, 14, 7, 0]
        return zip(values, offsets).map { value, days in
            ProductPricePoint(
                productName: product, category: category, unitLabel: unit,
                store: store, storeNameRaw: store.name, price: value,
                date: daysAgo(days, hour: 12, minute: 0),
                source: .receipt, isUserPurchase: true
            )
        }
    }

    /// A single current price at another store, from the remote price-comparison provider.
    private static func remote(
        product: String, category: String, unit: String,
        store: Store, price: Double, note: String? = nil
    ) -> ProductPricePoint {
        ProductPricePoint(
            productName: product, category: category, unitLabel: unit,
            store: store, storeNameRaw: store.name, price: price,
            date: daysAgo(0, hour: 9, minute: 0),
            source: .remote, note: note, isUserPurchase: false
        )
    }

    private static func makePricePoints(stores: [Store]) -> [ProductPricePoint] {
        let fresh = store("fresh", in: stores)
        let green = store("green", in: stores)
        let valu = store("valu", in: stores)
        let corner = store("corner", in: stores)
        let bulk = store("bulk", in: stores)

        var points: [ProductPricePoint] = []

        points += trend(product: "Oat Milk 1L", category: "Dairy", unit: "per litre",
                         store: fresh, values: [3.79, 3.69, 3.59, 3.59, 3.49, 3.59, 3.59])
        points += [
            remote(product: "Oat Milk 1L", category: "Dairy", unit: "per litre", store: green, price: 2.79, note: "Own brand"),
            remote(product: "Oat Milk 1L", category: "Dairy", unit: "per litre", store: valu, price: 2.99),
            remote(product: "Oat Milk 1L", category: "Dairy", unit: "per litre", store: corner, price: 3.89),
            remote(product: "Oat Milk 1L", category: "Dairy", unit: "per litre", store: bulk, price: 3.40),
        ]

        points += trend(product: "Free-range Eggs 12ct", category: "Dairy", unit: "per dozen",
                         store: fresh, values: [5.20, 5.49, 5.49, 5.65, 5.49, 5.49, 5.49])
        points += [
            remote(product: "Free-range Eggs 12ct", category: "Dairy", unit: "per dozen", store: valu, price: 4.79),
            remote(product: "Free-range Eggs 12ct", category: "Dairy", unit: "per dozen", store: bulk, price: 4.95),
            remote(product: "Free-range Eggs 12ct", category: "Dairy", unit: "per dozen", store: green, price: 5.20),
            remote(product: "Free-range Eggs 12ct", category: "Dairy", unit: "per dozen", store: corner, price: 5.99),
        ]

        points += trend(product: "Olive Oil 500ml", category: "Pantry", unit: "per 500ml",
                         store: fresh, values: [6.99, 6.79, 6.49, 6.49, 6.29, 6.49, 6.49])
        points += [
            remote(product: "Olive Oil 500ml", category: "Pantry", unit: "per 500ml", store: bulk, price: 5.49),
            remote(product: "Olive Oil 500ml", category: "Pantry", unit: "per 500ml", store: valu, price: 5.99),
            remote(product: "Olive Oil 500ml", category: "Pantry", unit: "per 500ml", store: green, price: 6.29),
            remote(product: "Olive Oil 500ml", category: "Pantry", unit: "per 500ml", store: corner, price: 7.10),
        ]

        points += trend(product: "Chicken Breast", category: "Meat", unit: "per kg",
                         store: fresh, values: [12.5, 12.0, 12.0, 11.8, 12.0, 12.0, 12.0])
        points += [
            remote(product: "Chicken Breast", category: "Meat", unit: "per kg", store: valu, price: 10.50),
            remote(product: "Chicken Breast", category: "Meat", unit: "per kg", store: green, price: 12.40),
            remote(product: "Chicken Breast", category: "Meat", unit: "per kg", store: bulk, price: 11.20),
            remote(product: "Chicken Breast", category: "Meat", unit: "per kg", store: corner, price: 13.90),
        ]

        return points
    }

    // MARK: - Shopping list ("Sage" minestrone build)

    private static func makeShoppingList(stores: [Store]) -> [ShoppingListItem] {
        let green = store("green", in: stores)
        let valu = store("valu", in: stores)
        let fresh = store("fresh", in: stores)

        return [
            ShoppingListItem(name: "Cannellini beans", quantityLabel: "2 ×", category: "Pantry", estimatedPrice: 1.98,
                              assignedStore: green, assignedStoreNameRaw: green.name, addedBySage: true),
            ShoppingListItem(name: "Crushed tomatoes", quantityLabel: "1 ×", category: "Pantry", estimatedPrice: 1.29,
                              assignedStore: green, assignedStoreNameRaw: green.name, addedBySage: true),
            ShoppingListItem(name: "Carrots", quantityLabel: "500 g", category: "Produce", estimatedPrice: 0.99,
                              assignedStore: green, assignedStoreNameRaw: green.name, isDone: true, addedBySage: true),
            ShoppingListItem(name: "Celery", quantityLabel: "1 ×", category: "Produce", estimatedPrice: 1.49,
                              assignedStore: green, assignedStoreNameRaw: green.name, addedBySage: true),
            ShoppingListItem(name: "Pancetta", quantityLabel: "150 g", category: "Meat", estimatedPrice: 3.20,
                              assignedStore: valu, assignedStoreNameRaw: valu.name, addedBySage: true),
            ShoppingListItem(name: "Parmesan", quantityLabel: "1 ×", category: "Dairy", estimatedPrice: 4.49,
                              assignedStore: valu, assignedStoreNameRaw: valu.name, addedBySage: true),
            ShoppingListItem(name: "Small pasta", quantityLabel: "500 g", category: "Pantry", estimatedPrice: 1.10,
                              assignedStore: valu, assignedStoreNameRaw: valu.name, addedBySage: true),
            ShoppingListItem(name: "Yellow onion", quantityLabel: "2 ×", category: "Produce", estimatedPrice: 0.70,
                              assignedStore: fresh, assignedStoreNameRaw: fresh.name, addedBySage: true),
            ShoppingListItem(name: "Garlic", quantityLabel: "1 ×", category: "Produce", estimatedPrice: 0.59,
                              assignedStore: fresh, assignedStoreNameRaw: fresh.name, isDone: true, addedBySage: true),
            ShoppingListItem(name: "Fresh basil", quantityLabel: "1 ×", category: "Produce", estimatedPrice: 2.49,
                              assignedStore: fresh, assignedStoreNameRaw: fresh.name, addedBySage: true),
            ShoppingListItem(name: "Vegetable stock", quantityLabel: "1 L", category: "Pantry", estimatedPrice: 1.79,
                              assignedStore: fresh, assignedStoreNameRaw: fresh.name, addedBySage: true),
        ]
    }

    // MARK: - Profile / gamification

    private static func makeProfile() -> UserProfile {
        let profile = UserProfile(
            displayName: "Alex",
            level: 3,
            levelName: "Smart Shopper",
            nextLevelName: "Bargain Pro",
            levelProgress: 0.64,
            streakWeeks: 7,
            scansThisMonth: 3,
            freeScanLimit: 5,
            monthlySavingsGoal: 60,
            hasCompletedOnboarding: true
        )
        let earned: Set<String> = ["streak", "switch", "fifty"]
        profile.badges = BadgeDefinition.all.map { definition in
            UserBadge(badgeID: definition.id, earnedAt: earned.contains(definition.id) ? .now : nil)
        }
        return profile
    }
}
