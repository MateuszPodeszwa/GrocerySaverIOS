import XCTest
import CoreLocation
@testable import GrocerySaver

@MainActor
final class StoreLocationVerifierTests: XCTestCase {
    private let verifier = StoreLocationVerifier(geocoder: CLGeocoder())

    private func receiptAtStore() -> Receipt {
        let store = Store(id: .fresh, name: "FreshMart", shortCode: "FM", area: "Riverside", latitude: 37.7849, longitude: -122.4094)
        return Receipt(store: store, storeNameRaw: "FreshMart", locationLabel: "Riverside", subtotal: 1, tax: 0, total: 1)
    }

    func testVerifiedWhenGPSNearStore() async {
        // ~50 m away.
        let gps = CLLocation(latitude: 37.78535, longitude: -122.4094)
        let result = await verifier.verify(receipt: receiptAtStore(), gpsLocation: gps)
        XCTAssertTrue(result.isVerified)
    }

    func testMismatchWhenGPSFar() async {
        // ~2 km away.
        let gps = CLLocation(latitude: 37.8030, longitude: -122.4094)
        let result = await verifier.verify(receipt: receiptAtStore(), gpsLocation: gps)
        if case .mismatch = result { } else { XCTFail("Expected mismatch, got \(result)") }
    }

    func testInsufficientDataWithoutGPS() async {
        let result = await verifier.verify(receipt: receiptAtStore(), gpsLocation: nil)
        XCTAssertEqual(result, .insufficientData)
    }
}
