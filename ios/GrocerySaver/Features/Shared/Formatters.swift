import Foundation

/// Receipt date/time labels matching the prototype ("Today · 6:12 PM", "Jun 11 · 5:40 PM").
enum ReceiptDate {
    private static let time: DateFormatter = make("h:mm a")
    private static let monthDay: DateFormatter = make("MMM d")
    private static let shortMonthDay: DateFormatter = make("MMM d")

    /// Full label with relative day name when recent, e.g. "Today · 6:12 PM".
    static func label(_ date: Date, now: Date = .now) -> String {
        "\(dayLabel(date, now: now)) · \(time.string(from: date))"
    }

    /// Compact label for dense lists, e.g. "Jun 11".
    static func short(_ date: Date) -> String {
        shortMonthDay.string(from: date)
    }

    private static func dayLabel(_ date: Date, now: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        return monthDay.string(from: date)
    }

    private static func make(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale(identifier: "en_US")
        return formatter
    }
}
