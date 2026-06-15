import Foundation
import CoreLocation

/// Cross-checks that the device's GPS position at scan time agrees with the
/// store on the receipt, before any data is contributed. This keeps the
/// community pool trustworthy: a price is only shared if we're confident *where*
/// it was actually paid, defeating spoofed or mistyped store locations.
struct StoreLocationVerifier {
    /// Maximum distance between the GPS fix and the resolved store location to
    /// accept as "verified at this store".
    var maxDistanceMeters: CLLocationDistance = 250

    enum Result: Equatable {
        case verified(distanceMeters: CLLocationDistance)
        case mismatch(distanceMeters: CLLocationDistance)
        /// Not enough location data to make a judgement (don't contribute).
        case insufficientData

        var isVerified: Bool { if case .verified = self { return true } else { return false } }
    }

    private let geocoder: CLGeocoder

    init(geocoder: CLGeocoder = CLGeocoder()) {
        self.geocoder = geocoder
    }

    /// Verifies a receipt's store against the GPS fix taken when it was scanned.
    /// Resolves the store location from its known coordinate, else by geocoding
    /// its printed address. `@MainActor` because it reads the `Receipt` model.
    @MainActor
    func verify(receipt: Receipt, gpsLocation: CLLocation?) async -> Result {
        guard let gpsLocation else { return .insufficientData }
        guard let storeLocation = await resolveStoreLocation(for: receipt) else { return .insufficientData }

        let distance = gpsLocation.distance(from: storeLocation)
        return distance <= maxDistanceMeters ? .verified(distanceMeters: distance) : .mismatch(distanceMeters: distance)
    }

    @MainActor
    private func resolveStoreLocation(for receipt: Receipt) async -> CLLocation? {
        if let coordinate = receipt.store?.coordinate {
            return CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        }
        guard let address = receipt.store?.addressLine ?? nonEmpty(receipt.locationLabel) else { return nil }
        let placemark = try? await geocoder.geocodeAddressString(address).first
        return placemark?.location
    }

    private func nonEmpty(_ string: String) -> String? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

// MARK: - Region code

/// Derives an ISO-3166 region code ("US-CA", "GB-ENG") for regional bucketing,
/// from a placemark or a coordinate. Kept tiny and dependency-free so the
/// sanitizer/contribution path can tag observations consistently.
enum RegionCode {
    static func from(placemark: CLPlacemark?) -> String {
        guard let placemark, let country = placemark.isoCountryCode else { return "ZZ" }
        if let admin = placemark.administrativeArea, !admin.isEmpty {
            return "\(country)-\(admin.uppercased())"
        }
        return country
    }

    /// Reverse-geocodes a coordinate to a region code, falling back to "ZZ".
    static func from(coordinate: CLLocationCoordinate2D, geocoder: CLGeocoder = CLGeocoder()) async -> String {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let placemark = try? await geocoder.reverseGeocodeLocation(location).first
        return from(placemark: placemark)
    }
}
