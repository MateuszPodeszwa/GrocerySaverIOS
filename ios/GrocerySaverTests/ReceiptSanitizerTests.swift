import XCTest
import CoreLocation
@testable import GrocerySaver

final class ReceiptSanitizerTests: XCTestCase {
    private let sanitizer = ReceiptSanitizer()

    func testDetectsSensitiveText() {
        XCTAssertTrue(sanitizer.containsSensitiveText("VISA card ending 1234"))
        XCTAssertTrue(sanitizer.containsSensitiveText("Loyalty points: 320"))
        XCTAssertTrue(sanitizer.containsSensitiveText("**** 5678"))
        XCTAssertTrue(sanitizer.containsSensitiveText("acct 998877665544"))
        XCTAssertTrue(sanitizer.containsSensitiveText("jane@example.com"))
        XCTAssertFalse(sanitizer.containsSensitiveText("Organic Bananas"))
        XCTAssertFalse(sanitizer.containsSensitiveText("Oat Milk 1L"))
    }

    func testBuildsAnonymisedObservationsAndRoundsCoordinates() {
        let store = Store(id: .fresh, name: "FreshMart", shortCode: "FM", area: "Riverside", latitude: 37.784912, longitude: -122.409393)
        let receipt = Receipt(store: store, storeNameRaw: "FreshMart", locationLabel: "Riverside", latitude: 37.784912, longitude: -122.409393, subtotal: 10, tax: 1, total: 11)
        receipt.lines = [
            ReceiptLineItem(name: "Oat Milk 1L", quantityLabel: "1 ×", price: 3.59, category: "Dairy"),
            ReceiptLineItem(name: "Loyalty points", quantityLabel: "1 ×", price: 0, category: "Other"),
            ReceiptLineItem(name: "Basil", quantityLabel: "1 ×", price: 2.49, category: "Produce", needsReview: true, reviewResolved: false),
        ]

        let observations = sanitizer.observations(from: receipt, regionCode: "US-CA", currencyCode: "USD")

        // Only the clean, confident, priced line survives.
        XCTAssertEqual(observations.count, 1)
        let observation = try! XCTUnwrap(observations.first)
        XCTAssertEqual(observation.productName, "Oat Milk 1L")
        XCTAssertEqual(observation.regionCode, "US-CA")
        // Coordinates rounded to 3 dp (~110 m).
        XCTAssertEqual(observation.latitude, 37.785, accuracy: 0.0005)
        XCTAssertEqual(observation.longitude, -122.409, accuracy: 0.0005)
    }

    func testNoLocationYieldsNoObservations() {
        let receipt = Receipt(storeNameRaw: "Unknown", locationLabel: "", subtotal: 1, tax: 0, total: 1)
        receipt.lines = [ReceiptLineItem(name: "Milk", quantityLabel: "1 ×", price: 1, category: "Dairy")]
        XCTAssertTrue(sanitizer.observations(from: receipt, regionCode: "ZZ", currencyCode: "USD").isEmpty)
    }
}
