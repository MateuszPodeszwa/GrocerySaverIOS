import Foundation

/// Pure, testable aggregations over receipt history that power the Home summary
/// and Insights dashboard (mirrors the `STATS` block in the prototype, but
/// computed from real `Receipt` data instead of hard-coded numbers).
enum SavingsAnalytics {
    private static var calendar: Calendar { .current }

    // MARK: Totals

    static func totalSaved(_ receipts: [Receipt], since: Date? = nil) -> Double {
        receipts
            .filter { since.map { $0 <= $1.date } ?? true }
            .reduce(0) { $0 + $1.estimatedSavings }
    }

    static func totalSpent(_ receipts: [Receipt], since: Date? = nil) -> Double {
        receipts
            .filter { since.map { $0 <= $1.date } ?? true }
            .reduce(0) { $0 + $1.total }
    }

    static func savedThisMonth(_ receipts: [Receipt], now: Date = .now) -> Double {
        totalSaved(receipts, since: startOfMonth(now))
    }

    static func savedThisYear(_ receipts: [Receipt], now: Date = .now) -> Double {
        totalSaved(receipts, since: startOfYear(now))
    }

    // MARK: Trends & breakdowns

    /// Spend vs. savings for each of the last `months` calendar months, oldest → newest.
    static func monthlyTrend(_ receipts: [Receipt], months: Int = 6, now: Date = .now) -> [MonthlySummary] {
        let formatter = DateFormatter()
        formatter.dateFormat = "LLL"

        return (0..<months).reversed().compactMap { offset -> MonthlySummary? in
            guard let monthStart = calendar.date(byAdding: .month, value: -offset, to: startOfMonth(now)),
                  let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) else { return nil }
            let inMonth = receipts.filter { $0.date >= monthStart && $0.date < monthEnd }
            return MonthlySummary(
                monthLabel: formatter.string(from: monthStart),
                totalSpend: inMonth.reduce(0) { $0 + $1.total },
                totalSaved: inMonth.reduce(0) { $0 + $1.estimatedSavings }
            )
        }
    }

    /// Share of spend per category across the given receipts, largest first.
    static func categoryBreakdown(_ receipts: [Receipt]) -> [CategorySpend] {
        var totals: [String: Double] = [:]
        for line in receipts.flatMap(\.lines) {
            totals[line.category, default: 0] += line.price
        }
        let grandTotal = totals.values.reduce(0, +)
        guard grandTotal > 0 else { return [] }

        return totals
            .map { CategorySpend(category: $0.key, amount: $0.value, percentage: $0.value / grandTotal * 100) }
            .sorted { $0.amount > $1.amount }
    }

    // MARK: Date helpers

    private static func startOfMonth(_ date: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }

    private static func startOfYear(_ date: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year], from: date)) ?? date
    }
}
