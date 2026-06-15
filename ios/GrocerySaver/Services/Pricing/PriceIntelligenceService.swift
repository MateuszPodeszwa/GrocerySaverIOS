import Foundation
import SwiftData
import CoreLocation

/// Cross-store price comparison, built from the user's own scanned-receipt
/// history (`ProductPricePoint`) and, when configured, enriched with the
/// community pool / `RemotePriceAPIClient` for stores the user hasn't visited.
///
/// `@MainActor`-isolated because it reads SwiftData through a `ModelContext`
/// (which is main-actor bound and not `Sendable`); the slow work (network /
/// CloudKit) still runs off the main thread inside the `await` calls.
@MainActor
protocol PriceIntelligenceService {
    /// Comparison for one tracked product, or `nil` if no price history exists for it.
    func comparison(for productName: String, location: CLLocation?, context: ModelContext) async -> ProductComparison?

    /// Comparisons for every product the user has price history for.
    func trackedComparisons(context: ModelContext) async -> [ProductComparison]

    /// Top "switch this product to a cheaper store" suggestions for the Home screen.
    func smartSwitches(limit: Int, context: ModelContext) async -> [SmartSwitchSuggestion]

    /// Records a price observation — called when a scanned receipt is saved.
    func recordPurchase(
        productName: String, category: String, unitLabel: String,
        store: Store?, storeNameRaw: String, price: Double, date: Date,
        isPromotional: Bool, context: ModelContext
    )
}

struct OnDevicePriceIntelligenceService: PriceIntelligenceService {
    /// Optional third-party price API (off unless `Secrets.xcconfig` is filled in).
    var remoteClient = RemotePriceAPIClient()
    /// The shared community pool (CloudKit). Defaults to a disabled no-op so the
    /// service is fully functional on local data alone (Null Object).
    var community: CommunityPriceRepository = DisabledCommunityPriceRepository()

    func comparison(for productName: String, location: CLLocation?, context: ModelContext) async -> ProductComparison? {
        let points = fetchPoints(productName: productName, context: context)
        guard !points.isEmpty else { return nil }

        // Merge external sources: third-party API + community pool. Both are
        // adapted to `RemotePriceQuote`, so `build` treats them uniformly.
        var quotes: [RemotePriceQuote] = []
        if remoteClient.isConfigured {
            quotes += (try? await remoteClient.fetchPrices(
                productName: productName,
                latitude: location?.coordinate.latitude,
                longitude: location?.coordinate.longitude
            )) ?? []
        }
        // Community prices: same currency only, non-promo, and recent (prices
        // drift), so the comparison reflects today's normal shelf price.
        let cutoff = Date.now.addingTimeInterval(-Self.recencyWindow)
        let communityObservations = await community.fetchRegionalPrices(
            productName: productName, near: location?.coordinate,
            radiusMeters: 5_000, currencyCode: AppContext.currencyCode
        )
        quotes += communityObservations
            .filter { !$0.isPromotional && $0.currencyCode == AppContext.currencyCode && $0.purchaseDate >= cutoff }
            .map(\.asQuote)

        let knownStores = (try? context.fetch(FetchDescriptor<Store>())) ?? []
        return build(productName: productName, points: points, remoteQuotes: quotes, knownStores: knownStores)
    }

    func trackedComparisons(context: ModelContext) async -> [ProductComparison] {
        let allPoints = (try? context.fetch(FetchDescriptor<ProductPricePoint>())) ?? []
        let grouped = Dictionary(grouping: allPoints, by: \.productName)
        return grouped
            .compactMap { productName, points in
                build(productName: productName, points: points, remoteQuotes: [], knownStores: [])
            }
            .sorted { $0.productName < $1.productName }
    }

    func smartSwitches(limit: Int, context: ModelContext) async -> [SmartSwitchSuggestion] {
        let comparisons = await trackedComparisons(context: context)
        let suggestions = comparisons.compactMap { comparison -> SmartSwitchSuggestion? in
            guard let cheapest = comparison.cheapestEntry, let yours = comparison.yourEntry,
                  cheapest.storeID != yours.storeID, comparison.potentialSavings > 0.01 else { return nil }
            return SmartSwitchSuggestion(
                productName: comparison.productName,
                fromStoreID: yours.storeID,
                toStoreID: cheapest.storeID,
                toStoreName: cheapest.storeName,
                savingsPerItem: comparison.potentialSavings,
                frequencyLabel: Self.frequencyLabel(for: comparison.productName, category: comparison.category)
            )
        }
        return Array(suggestions.sorted { $0.savingsPerItem > $1.savingsPerItem }.prefix(limit))
    }

    func recordPurchase(
        productName: String, category: String, unitLabel: String,
        store: Store?, storeNameRaw: String, price: Double, date: Date,
        isPromotional: Bool, context: ModelContext
    ) {
        context.insert(ProductPricePoint(
            productName: productName, category: category, unitLabel: unitLabel,
            store: store, storeNameRaw: storeNameRaw, price: price,
            currencyCode: AppContext.currencyCode, date: date,
            source: .receipt, isPromotional: isPromotional, isUserPurchase: true
        ))
    }

    /// History older than this is treated as stale for the "normal price"
    /// baseline (prices drift with inflation/seasonality); recent observations win.
    private static let recencyWindow: TimeInterval = 120 * 24 * 60 * 60

    // MARK: - Helpers

    private func fetchPoints(productName: String, context: ModelContext) -> [ProductPricePoint] {
        let descriptor = FetchDescriptor<ProductPricePoint>(
            predicate: #Predicate { $0.productName == productName }
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Builds a `ProductComparison` from local price history plus any remote
    /// quotes for stores not already represented locally.
    private func build(
        productName: String,
        points: [ProductPricePoint],
        remoteQuotes: [RemotePriceQuote],
        knownStores: [Store]
    ) -> ProductComparison? {
        guard let sample = points.first else { return nil }
        // Never mix currencies (e.g. a price recorded while travelling in the EU
        // must not pollute a GBP comparison).
        let currency = AppContext.currencyCode
        let sortedAscending = points
            .filter { $0.currencyCode == currency }
            .sorted { $0.date < $1.date }
        guard !sortedAscending.isEmpty else { return nil }
        let cutoff = Date.now.addingTimeInterval(-Self.recencyWindow)

        // Per store, the representative "normal" price: most recent non-promo
        // within the recency window; fall back to most recent non-promo, then to
        // most recent of any kind. This keeps promos and stale prices out.
        let grouped = Dictionary(grouping: sortedAscending) { $0.store?.id ?? $0.storeNameRaw }
        var latestByKey: [String: ProductPricePoint] = [:]
        for (key, pts) in grouped {
            let nonPromo = pts.filter { !$0.isPromotional }
            latestByKey[key] = nonPromo.last(where: { $0.date >= cutoff }) ?? nonPromo.last ?? pts.last
        }

        let userPoints = sortedAscending.filter(\.isUserPurchase)
        let userNonPromo = userPoints.filter { !$0.isPromotional }
        let yourKey = userPoints.last.map { $0.store?.id ?? $0.storeNameRaw }

        var entries = latestByKey.map { key, point in
            StorePriceEntry(
                storeID: point.store?.id ?? key,
                storeName: point.store?.name ?? point.storeNameRaw,
                price: point.price,
                note: point.note,
                isYou: key == yourKey,
                isCheapest: false
            )
        }

        // External/community quotes can include many observations for the same
        // store; group by store and use the median price (robust to outliers and
        // bad data) before adding stores we don't already have a local price for.
        let quotesByStore = Dictionary(grouping: remoteQuotes) { quote -> String in
            knownStores.first { $0.name.caseInsensitiveCompare(quote.storeName) == .orderedSame }?.id ?? quote.storeName
        }
        for (key, group) in quotesByStore where latestByKey[key] == nil {
            guard let representative = group.first else { continue }
            let matchedStore = knownStores.first { $0.id == key }
            entries.append(StorePriceEntry(
                storeID: matchedStore?.id ?? representative.storeName,
                storeName: matchedStore?.name ?? representative.storeName,
                price: Self.median(group.map(\.price)),
                note: representative.note,
                isYou: false,
                isCheapest: false
            ))
        }

        entries.sort { $0.price < $1.price }
        if let minPrice = entries.first?.price {
            entries = entries.map {
                StorePriceEntry(storeID: $0.storeID, storeName: $0.storeName, price: $0.price, note: $0.note, isYou: $0.isYou, isCheapest: $0.price == minPrice)
            }
        }

        // "What you usually pay" = most recent non-promo purchase, so a one-off
        // offer doesn't understate your normal spend.
        let yourPrice = userNonPromo.last?.price ?? userPoints.last?.price ?? entries.first(where: \.isYou)?.price ?? entries.first?.price ?? 0
        let trendSource = userNonPromo.count >= 2 ? userNonPromo : userPoints
        let trendValues = trendSource.suffix(7).map(\.price)

        return ProductComparison(
            productName: productName,
            category: sample.category,
            unitLabel: sample.unitLabel,
            yourAveragePrice: yourPrice,
            storePrices: entries,
            trend: trendValues
        )
    }

    /// Median of a non-empty set of prices (used to aggregate community quotes).
    private static func median(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid]
    }

    /// Best-effort purchase cadence label for the "smart switch" cards, used until
    /// the app has enough history to infer a real per-product frequency.
    private static func frequencyLabel(for productName: String, category: String) -> String {
        let knownWeekly: Set<String> = ["Oat Milk 1L", "Free-range Eggs 12ct", "Chicken Breast"]
        if knownWeekly.contains(productName) { return "buy weekly" }
        switch category {
        case "Produce", "Dairy", "Meat", "Bakery": return "buy weekly"
        default: return "buy monthly"
        }
    }
}
