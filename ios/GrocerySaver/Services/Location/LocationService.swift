import Foundation
import CoreLocation
import Observation

/// Wraps Core Location for receipt geotagging and "which store am I at" matching.
@MainActor
@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    var currentLocation: CLLocation?
    var authorizationStatus: CLAuthorizationStatus
    var placemarkLabel: String?

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func requestLocation() {
        manager.requestLocation()
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            self.currentLocation = location
            await self.reverseGeocode(location)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

    private func reverseGeocode(_ location: CLLocation) async {
        let geocoder = CLGeocoder()
        if let placemark = try? await geocoder.reverseGeocodeLocation(location).first {
            placemarkLabel = Self.formatPlacemark(placemark)
        }
    }

    private static func formatPlacemark(_ placemark: CLPlacemark) -> String? {
        guard let name = placemark.name else { return nil }
        if let locality = placemark.locality, !name.contains(locality) {
            return "\(name), \(locality)"
        }
        return name
    }

    /// The closest known `Store` to `location`, if any is within `maxDistanceMeters`.
    func nearestStore(to location: CLLocation, among stores: [Store], maxDistanceMeters: Double = 300) -> Store? {
        stores
            .compactMap { store -> (Store, CLLocationDistance)? in
                guard let coordinate = store.coordinate else { return nil }
                let storeLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
                return (store, location.distance(from: storeLocation))
            }
            .filter { $0.1 <= maxDistanceMeters }
            .min { $0.1 < $1.1 }
            .map(\.0)
    }

    /// A short label for `location` — reverse-geocoded address if available, else coordinates.
    func label(for location: CLLocation) -> String {
        placemarkLabel ?? String(format: "%.4f, %.4f", location.coordinate.latitude, location.coordinate.longitude)
    }
}
