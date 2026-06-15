import Foundation
import MapKit
import CoreLocation

/// Resolves the *real* store behind a receipt using Apple Maps (`MKLocalSearch`),
/// so the app can:
///  - confirm the named chain actually exists at/near the receipt's location
///    (defends against typos and spoofed data),
///  - tag a receipt with the store's true coordinates even when the user scans
///    from home (where GPS ≠ store), and
///  - add previously-unknown stores to the database with a full location.
struct ResolvedStore {
    let name: String
    let coordinate: CLLocationCoordinate2D
    let address: String?

    func distance(from location: CLLocation) -> CLLocationDistance {
        location.distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
    }
}

struct StoreResolver {
    /// Search radius for matching a named store around a hint coordinate.
    var searchRadiusMeters: CLLocationDistance = 8_000

    /// Finds the nearest point-of-interest matching `name` around `coordinate`
    /// (the GPS fix, or a geocoded receipt address). Returns `nil` if nothing
    /// plausible is found — the caller then keeps the raw store name only.
    func resolve(name: String, near coordinate: CLLocationCoordinate2D?) async -> ResolvedStore? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return nil }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.resultTypes = .pointOfInterest
        if let coordinate {
            request.region = MKCoordinateRegion(center: coordinate, latitudinalMeters: searchRadiusMeters, longitudinalMeters: searchRadiusMeters)
        }

        guard let response = try? await MKLocalSearch(request: request).start() else { return nil }
        let candidates = response.mapItems.compactMap { item -> ResolvedStore? in
            let placemark = item.placemark
            return ResolvedStore(name: item.name ?? trimmed, coordinate: placemark.coordinate, address: Self.formatAddress(placemark))
        }
        guard !candidates.isEmpty else { return nil }

        // Prefer the closest candidate to the hint; otherwise the first result.
        if let coordinate {
            let hint = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            return candidates.min { $0.distance(from: hint) < $1.distance(from: hint) }
        }
        return candidates.first
    }

    private static func formatAddress(_ placemark: MKPlacemark) -> String? {
        let parts = [placemark.subThoroughfare, placemark.thoroughfare, placemark.locality].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }
}

extension MKMapItem {
    /// Opens this store in Apple Maps with driving directions.
    static func open(name: String, coordinate: CLLocationCoordinate2D) {
        let placemark = MKPlacemark(coordinate: coordinate)
        let item = MKMapItem(placemark: placemark)
        item.name = name
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
}
