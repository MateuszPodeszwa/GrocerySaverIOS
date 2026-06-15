import Foundation
import CoreLocation

/// A single, fully-anonymised price observation shared with the community pool.
///
/// This is the **only** data shape that ever leaves the device. By construction
/// it contains no personal data (GDPR Art. 4 / CCPA): no name, no Apple user id,
/// no loyalty-card or payment-card fragments, no receipt image, no free text.
/// `ReceiptSanitizer` is the single place allowed to build these, so the privacy
/// guarantee lives in one auditable spot (Single Responsibility).
struct PriceObservation: Identifiable, Hashable, Codable {
    /// Random per-observation id — deliberately unlinkable to the user or to
    /// other observations from the same receipt.
    let id: UUID

    /// Normalised product key (e.g. "Oat Milk 1L"), matching `ProductPricePoint.productName`.
    let productName: String
    let category: String
    let unitLabel: String

    /// Store display name and a stable place key (POI/store id when known).
    let storeName: String
    let storeKey: String

    /// Coarse location of the store (not the user). Rounded by `ReceiptSanitizer`
    /// to ~110 m so it can't pinpoint a home address.
    let latitude: Double
    let longitude: Double
    /// ISO 3166 region code (e.g. "US-CA", "GB-ENG") for regional bucketing/queries.
    let regionCode: String

    let price: Double
    let currencyCode: String
    /// True if this was a promo/sale price (kept out of the "normal" baseline).
    let isPromotional: Bool

    /// Date the purchase happened and the date it was contributed.
    let purchaseDate: Date
    let contributedAt: Date

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

extension PriceObservation {
    /// Adapts a community observation into the same `RemotePriceQuote` shape the
    /// pricing layer already understands (Adapter pattern), so community data and
    /// any third-party API are merged through one path.
    var asQuote: RemotePriceQuote {
        RemotePriceQuote(
            storeName: storeName,
            price: price,
            address: nil,
            latitude: latitude,
            longitude: longitude,
            note: "Community price"
        )
    }
}
