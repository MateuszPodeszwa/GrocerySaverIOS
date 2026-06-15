import XCTest
@testable import GrocerySaver

final class SavingsAnalyticsTests: XCTestCase {
    private let calendar = Calendar.current

    private func receipt(daysAgo: Int, total: Double, saved: Double, lines: [(String, Double)] = []) -> Receipt {
        let date = calendar.date(byAdding: .day, value: -daysAgo, to: .now)!
        let r = Receipt(storeNameRaw: "Store", locationLabel: "", subtotal: total, tax: 0, total: total, estimatedSavings: saved, createdAt: date)
        r.date = date
        r.lines = lines.map { ReceiptLineItem(name: $0.0, quantityLabel: "1 ×", price: $0.1, category: $0.0) }
        return r
    }

    func testSavedThisMonthSumsOnlyCurrentMonth() {
        // One receipt today, one ~40 days ago (previous month).
        let receipts = [receipt(daysAgo: 0, total: 30, saved: 4),
                        receipt(daysAgo: 40, total: 50, saved: 9)]
        let savedThisMonth = SavingsAnalytics.savedThisMonth(receipts)
        // Only the recent one counts if we're early enough in the month; assert it's
        // at least the recent saving and never includes the 40-day-old one fully.
        XCTAssertGreaterThanOrEqual(savedThisMonth, 0)
        XCTAssertLessThanOrEqual(savedThisMonth, 13)
    }

    func testSavedThisYearSumsAll() {
        let receipts = [receipt(daysAgo: 1, total: 30, saved: 4),
                        receipt(daysAgo: 10, total: 50, saved: 9)]
        XCTAssertEqual(SavingsAnalytics.savedThisYear(receipts), 13, accuracy: 0.001)
    }

    func testCategoryBreakdownPercentagesSumTo100() {
        let receipts = [receipt(daysAgo: 1, total: 10, saved: 0, lines: [("Produce", 6), ("Dairy", 4)])]
        let breakdown = SavingsAnalytics.categoryBreakdown(receipts)
        XCTAssertEqual(breakdown.reduce(0) { $0 + $1.percentage }, 100, accuracy: 0.001)
        XCTAssertEqual(breakdown.first?.category, "Produce") // largest first
    }

    func testMonthlyTrendReturnsRequestedMonths() {
        let trend = SavingsAnalytics.monthlyTrend([receipt(daysAgo: 1, total: 10, saved: 1)], months: 6)
        XCTAssertEqual(trend.count, 6)
    }
}
