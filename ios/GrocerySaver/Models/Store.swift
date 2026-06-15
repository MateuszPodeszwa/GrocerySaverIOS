import SwiftUI
import SwiftData
import CoreLocation

/// Stable identifier for a `Store` record. Seed stores use short slugs
/// ("fresh", "green", ...) so `BrandColor` can assign them the exact
/// palette from the prototype; stores discovered later via location get a
/// UUID string and fall back to a hashed palette color.
typealias StoreID = String

/// Stable slugs for the seed stores, so `Theme`/`BrandColor`/`SampleData` can
/// refer to them symbolically (e.g. `.fresh`) instead of repeating string
/// literals. Stores discovered at runtime use a UUID string instead.
extension StoreID {
    static let fresh: StoreID = "fresh"
    static let green: StoreID = "green"
    static let valu: StoreID = "valu"
    static let corner: StoreID = "corner"
    static let bulk: StoreID = "bulk"
}

extension BrandColor {
    /// Extra hues used for stores discovered at runtime (not in the seed palette).
    private static let fallbackPalette: [String] = [
        "15A85A", "3A8DDE", "E8893A", "A05CD6", "D6485C",
        "2DB6C4", "C4972D", "5C8AD6", "57B894", "C45C8A",
    ]

    /// Deterministic color for any store id — exact match for seed stores,
    /// hash-based pick from `fallbackPalette` for everything else.
    static func store(_ id: StoreID) -> Color {
        if let hex = storeHex[id] { return Color(hex: hex) }
        let index = abs(id.hashValue) % fallbackPalette.count
        return Color(hex: fallbackPalette[index])
    }

    static func storeHexValue(_ id: StoreID) -> String {
        if let hex = storeHex[id] { return hex }
        let index = abs(id.hashValue) % fallbackPalette.count
        return fallbackPalette[index]
    }
}

@Model
final class Store {
    @Attribute(.unique) var id: StoreID
    var name: String
    var shortCode: String
    var area: String
    var addressLine: String?
    var latitude: Double?
    var longitude: Double?

    @Relationship(deleteRule: .nullify, inverse: \Receipt.store)
    var receipts: [Receipt] = []

    init(
        id: StoreID = UUID().uuidString,
        name: String,
        shortCode: String,
        area: String,
        addressLine: String? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.shortCode = shortCode
        self.area = area
        self.addressLine = addressLine
        self.latitude = latitude
        self.longitude = longitude
    }

    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var color: Color { BrandColor.store(id) }

    /// Derives a 2-letter monogram from the store name if `shortCode` wasn't set explicitly.
    static func monogram(for name: String) -> String {
        let words = name.split(separator: " ")
        if words.count >= 2 {
            return String(words[0].prefix(1) + words[1].prefix(1)).uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }
}
