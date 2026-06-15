import XCTest
@testable import GrocerySaver

final class HeuristicReceiptParserTests: XCTestCase {
    private let parser = HeuristicReceiptParser()

    func testParsesItemsAndTotals() async throws {
        let ocr = """
        FRESHMART
        210 Riverside Ave
        Organic Bananas 2.39
        Oat Milk 1L 7.18
        Free-range Eggs 5.49
        Subtotal 15.06
        Tax 0.74
        Total 15.80
        VISA card ending 1234
        Thank you
        """

        let parsed = try await parser.parse(ocrText: ocr)

        XCTAssertEqual(parsed.storeName, "FRESHMART")
        XCTAssertEqual(parsed.subtotal, 15.06, accuracy: 0.001)
        XCTAssertEqual(parsed.tax, 0.74, accuracy: 0.001)
        XCTAssertEqual(parsed.total, 15.80, accuracy: 0.001)
        // 3 product lines; tender/thank-you/subtotal/tax/total excluded.
        XCTAssertEqual(parsed.items.count, 3)
        XCTAssertEqual(parsed.items.first?.name, "Organic Bananas")
        XCTAssertEqual(parsed.items.first?.price ?? 0, 2.39, accuracy: 0.001)
    }

    func testIsAlwaysAvailable() {
        XCTAssertTrue(parser.isAvailable)
    }
}
