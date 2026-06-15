import Foundation
import CoreLocation

/// Read/write access to the shared, anonymised community price pool.
///
/// Abstracted as a protocol so the storage backend (CloudKit by default) can be
/// swapped for a self-hosted API without touching the pricing logic that
/// consumes it (Dependency Inversion). The community pool is what makes the app
/// get smarter as more people in a region contribute: the more verified scans,
/// the more accurate the cross-store comparisons become for everyone nearby.
protocol CommunityPriceRepository {
    /// Whether the backend is reachable (e.g. the user is signed into iCloud).
    func isAvailable() async -> Bool

    /// Uploads verified, anonymised observations. No-op if `observations` is empty.
    func contribute(_ observations: [PriceObservation]) async throws

    /// Fetches recent community prices for a product near a coordinate, scoped to
    /// a currency so markets are never mixed (GBP vs EUR). Used to enrich
    /// comparisons for stores the user hasn't personally visited.
    func fetchRegionalPrices(
        productName: String,
        near coordinate: CLLocationCoordinate2D?,
        radiusMeters: CLLocationDistance,
        currencyCode: String?
    ) async -> [PriceObservation]

    /// Aggregate community activity near a store, for the "X shoppers saved Y"
    /// social-proof stats in detail views.
    func communityStats(near coordinate: CLLocationCoordinate2D, radiusMeters: CLLocationDistance, currencyCode: String?) async -> CommunityStats
}

extension CommunityPriceRepository {
    func fetchRegionalPrices(productName: String, near coordinate: CLLocationCoordinate2D?) async -> [PriceObservation] {
        await fetchRegionalPrices(productName: productName, near: coordinate, radiusMeters: 5_000, currencyCode: AppContext.currencyCode)
    }
}

/// Social-proof aggregates for a store/area, surfaced in receipt/compare detail.
struct CommunityStats: Equatable {
    var recentShoppers: Int
    var observationCount: Int
    /// Estimated total saved by the community here recently, in the active currency.
    var estimatedSavings: Double

    static let empty = CommunityStats(recentShoppers: 0, observationCount: 0, estimatedSavings: 0)
}

/// Inert repository used when community sharing is disabled or unconfigured —
/// keeps the app fully functional on local data alone (Null Object pattern).
struct DisabledCommunityPriceRepository: CommunityPriceRepository {
    func isAvailable() async -> Bool { false }
    func contribute(_ observations: [PriceObservation]) async throws {}
    func fetchRegionalPrices(productName: String, near coordinate: CLLocationCoordinate2D?, radiusMeters: CLLocationDistance, currencyCode: String?) async -> [PriceObservation] { [] }
    func communityStats(near coordinate: CLLocationCoordinate2D, radiusMeters: CLLocationDistance, currencyCode: String?) async -> CommunityStats { .empty }
}
