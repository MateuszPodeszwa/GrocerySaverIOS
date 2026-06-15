import SwiftUI
import SwiftData

/// Insights tab: a segmented switch between cross-store price comparison and
/// savings/spend history. Mirrors `screen-insights.jsx`.
struct InsightsView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Receipt.date, order: .reverse) private var receipts: [Receipt]

    @State private var segment = "compare"
    @State private var comparisons: [ProductComparison] = []

    private var theme: AppTheme { themeManager.theme }

    var body: some View {
        NavigationStack {
            ScreenScroll(theme: theme, gradient: true) {
                Text("Insights")
                    .font(.system(size: 30, weight: .heavy)).tracking(-0.7)
                    .foregroundStyle(theme.label)
                    .padding(.top, 6).padding(.bottom, 14)

                GSSegmented(
                    options: [.init(id: "compare", label: "Compare prices"), .init(id: "history", label: "History")],
                    selection: $segment, theme: theme
                )
                .padding(.bottom, 18)

                if segment == "compare" {
                    CompareListView(theme: theme, comparisons: comparisons)
                } else {
                    HistoryView(theme: theme, receipts: receipts)
                }
            }
            .navigationDestination(for: Receipt.self) { ReceiptDetailView(receipt: $0) }
            .navigationDestination(for: ProductRoute.self) { CompareDetailView(productName: $0.productName) }
        }
        .task(id: receipts.count) {
            comparisons = await env.priceService.trackedComparisons(context: modelContext)
        }
    }
}

// MARK: - Compare list

private struct CompareListView: View {
    let theme: AppTheme
    let comparisons: [ProductComparison]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                GSIcon(name: .search, size: 18).foregroundStyle(theme.tertiary)
                Text("Search a product to compare").font(.system(size: 16)).foregroundStyle(theme.tertiary)
                Spacer()
            }
            .padding(.horizontal, 13).padding(.vertical, 10)
            .background(theme.fill)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.bottom, 18)

            SectionHeader(title: "Tracked for you", theme: theme)

            if comparisons.isEmpty {
                EmptyStateView(theme: theme, icon: .chart,
                               title: "No tracked products yet",
                               message: "Scan a few receipts and we'll start comparing your regular buys across stores.")
            } else {
                VStack(spacing: 12) {
                    ForEach(comparisons) { comparison in
                        NavigationLink(value: ProductRoute(productName: comparison.productName)) {
                            CompareRow(theme: theme, comparison: comparison)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

private struct CompareRow: View {
    let theme: AppTheme
    let comparison: ProductComparison

    var body: some View {
        GSCard(theme: theme, padding: 15) {
            VStack(spacing: 13) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(comparison.productName).font(.system(size: 16.5, weight: .bold)).foregroundStyle(theme.label)
                        Text("\(comparison.category) · \(comparison.unitLabel)").font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                    }
                    Spacer(minLength: 0)
                    GSIcon(name: .chevronRight, size: 18).foregroundStyle(theme.tertiary)
                }
                if let best = comparison.cheapestEntry {
                    HStack(spacing: 10) {
                        StoreCodeBadge(theme: theme, storeID: best.storeID, code: best.storeName, size: 32)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Cheapest · \(best.storeName)").font(.system(size: 12)).foregroundStyle(theme.secondary)
                            Text(Money.string(best.price)).font(.gsMono(15, weight: .bold)).foregroundStyle(theme.accent)
                        }
                        Spacer(minLength: 0)
                        if comparison.potentialSavings > 0.001 {
                            VStack(spacing: 1) {
                                Text("−\(Money.string(comparison.potentialSavings))").font(.gsMono(14, weight: .heavy)).foregroundStyle(theme.accentText)
                                Text("vs you pay").font(.system(size: 10, weight: .semibold)).foregroundStyle(theme.accentText.opacity(0.8))
                            }
                            .padding(.horizontal, 11).padding(.vertical, 6)
                            .background(theme.accentSoft)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                }
            }
        }
    }
}

// MARK: - History

private struct HistoryView: View {
    let theme: AppTheme
    let receipts: [Receipt]

    private var trend: [MonthlySummary] { SavingsAnalytics.monthlyTrend(receipts) }
    private var categories: [CategorySpend] { SavingsAnalytics.categoryBreakdown(receipts) }
    private var spentThisMonth: Double { SavingsAnalytics.totalSpent(receipts.filter { Calendar.current.isDate($0.date, equalTo: .now, toGranularity: .month) }) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeader(title: "Monthly spend", theme: theme)
            spendCard.padding(.bottom, 16)

            if !categories.isEmpty {
                SectionHeader(title: "Where it goes", theme: theme)
                categoryCard.padding(.bottom, 16)
            }

            SectionHeader(title: "All receipts", theme: theme)
            allReceiptsCard
        }
    }

    private var spendCard: some View {
        let maxSpend = max(trend.map(\.totalSpend).max() ?? 1, 1)
        return GSCard(theme: theme, padding: 18) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Money.string(spentThisMonth)).font(.gsMono(26, weight: .heavy)).foregroundStyle(theme.label)
                    Text("so far this month").font(.system(size: 13)).foregroundStyle(theme.secondary)
                    Spacer()
                }
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(trend) { month in
                        VStack(spacing: 7) {
                            BarColumn(theme: theme, spend: month.totalSpend, saved: month.totalSaved, maxValue: maxSpend, highlighted: month.id == trend.last?.id)
                            Text(month.monthLabel)
                                .font(.system(size: 11, weight: month.id == trend.last?.id ? .bold : .medium))
                                .foregroundStyle(month.id == trend.last?.id ? theme.label : theme.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 130)
                HStack(spacing: 16) {
                    LegendDot(theme: theme, color: theme.fill, label: "Spent", bordered: true)
                    LegendDot(theme: theme, color: theme.up, label: "Saved", bordered: false)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var categoryCard: some View {
        GSCard(theme: theme, padding: 18) {
            HStack(spacing: 20) {
                DonutChart(theme: theme, slices: categories, centerTop: "This month", centerValue: Money.string(categories.reduce(0) { $0 + $1.amount }))
                    .frame(width: 116, height: 116)
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(categories) { category in
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 3).fill(BrandColor.category(category.category)).frame(width: 10, height: 10)
                            Text(category.category).font(.system(size: 13)).foregroundStyle(theme.label)
                            Spacer()
                            Text("\(Int(category.percentage.rounded()))%").font(.gsMono(13, weight: .bold)).foregroundStyle(theme.secondary)
                        }
                    }
                }
            }
        }
    }

    private var allReceiptsCard: some View {
        GSCard(theme: theme, padding: 0) {
            VStack(spacing: 0) {
                ForEach(Array(receipts.enumerated()), id: \.element.id) { index, receipt in
                    NavigationLink(value: receipt) { ReceiptListRow(theme: theme, receipt: receipt) }
                        .buttonStyle(.plain)
                    if index < receipts.count - 1 {
                        Divider().background(theme.separator).padding(.leading, 66)
                    }
                }
            }
        }
    }
}

// MARK: - History chart pieces

private struct BarColumn: View {
    let theme: AppTheme
    let spend: Double
    let saved: Double
    let maxValue: Double
    let highlighted: Bool

    var body: some View {
        GeometryReader { geo in
            let fullHeight = geo.size.height
            let spendHeight = maxValue > 0 ? CGFloat(spend / maxValue) * fullHeight : 0
            let savedHeight = maxValue > 0 ? CGFloat(saved / maxValue) * fullHeight : 0
            VStack {
                Spacer(minLength: 0)
                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 7).fill(highlighted ? theme.accentSoft : theme.fill)
                    Rectangle().fill(theme.up.opacity(0.85)).frame(height: savedHeight)
                }
                .frame(height: max(spendHeight, 4))
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(highlighted ? theme.accent : .clear, lineWidth: 1.5))
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: 30)
    }
}

private struct LegendDot: View {
    let theme: AppTheme
    let color: Color
    let label: String
    let bordered: Bool

    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4).fill(color).frame(width: 12, height: 12)
                .overlay(bordered ? RoundedRectangle(cornerRadius: 4).strokeBorder(theme.quaternary, lineWidth: 1) : nil)
            Text(label).font(.system(size: 12)).foregroundStyle(theme.secondary)
        }
    }
}

/// Conic donut chart for category breakdown.
private struct DonutChart: View {
    let theme: AppTheme
    let slices: [CategorySpend]
    let centerTop: String
    let centerValue: String

    var body: some View {
        ZStack {
            Circle().fill(AngularGradient(gradient: Gradient(stops: stops), center: .center))
            Circle().fill(theme.card).padding(16)
            VStack(spacing: 0) {
                Text(centerTop).font(.system(size: 11)).foregroundStyle(theme.secondary)
                Text(centerValue).font(.gsMono(16, weight: .heavy)).foregroundStyle(theme.label)
            }
        }
    }

    private var stops: [Gradient.Stop] {
        var result: [Gradient.Stop] = []
        var acc = 0.0
        for slice in slices {
            let from = acc / 100
            acc += slice.percentage
            let to = acc / 100
            let color = BrandColor.category(slice.category)
            result.append(.init(color: color, location: from))
            result.append(.init(color: color, location: to))
        }
        return result
    }
}

// MARK: - Shared rows

/// Compact receipt row used in history and search lists.
struct ReceiptListRow: View {
    let theme: AppTheme
    let receipt: Receipt

    var body: some View {
        HStack(spacing: 13) {
            ReceiptBadge(theme: theme, receipt: receipt, size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(receipt.displayStoreName).font(.system(size: 15.5, weight: .semibold)).foregroundStyle(theme.label)
                Text(ReceiptDate.label(receipt.date)).font(.system(size: 12.5)).foregroundStyle(theme.secondary)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 2) {
                Text(Money.string(receipt.total)).font(.gsMono(15.5, weight: .bold)).foregroundStyle(theme.label)
                Text("saved \(Money.string(receipt.estimatedSavings))").font(.system(size: 12, weight: .bold)).foregroundStyle(theme.accent)
            }
        }
        .padding(.horizontal, 15).padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}

/// Store badge for a receipt that may not be matched to a known `Store`.
struct ReceiptBadge: View {
    let theme: AppTheme
    let receipt: Receipt
    var size: CGFloat = 38

    var body: some View {
        if let store = receipt.store {
            StoreBadgeView(store: store, size: size)
        } else {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(theme.fillStrong).frame(width: size, height: size)
                .overlay(Text(Store.monogram(for: receipt.displayStoreName)).font(.system(size: size * 0.34, weight: .bold)).foregroundStyle(theme.secondary))
        }
    }
}

/// Gradient monogram tile from a store id + code, when no `Store` object is at hand.
struct StoreCodeBadge: View {
    let theme: AppTheme
    let storeID: StoreID
    let code: String
    var size: CGFloat = 32

    var body: some View {
        let hex = BrandColor.storeHexValue(storeID)
        Text(String(Store.monogram(for: code)))
            .font(.system(size: size * 0.36, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(LinearGradient(colors: [Color(hex: hex), Color.shade(hex, -18)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

/// Simple empty-state placeholder reused across screens.
struct EmptyStateView: View {
    let theme: AppTheme
    let icon: GSIcon.Name
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            GSIcon(name: icon, size: 34).foregroundStyle(theme.tertiary)
            Text(title).font(.system(size: 16, weight: .bold)).foregroundStyle(theme.label)
            Text(message).font(.system(size: 13)).foregroundStyle(theme.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30).padding(.horizontal, 20)
    }
}
