import SwiftUI
import SwiftData

/// Cross-store price breakdown for a single product, with the user's price
/// trend and a one-tap "add to shopping list" at the cheapest store.
/// Mirrors `CompareDetail` in `screen-insights.jsx`.
struct CompareDetailView: View {
    let productName: String

    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query private var stores: [Store]

    @State private var comparison: ProductComparison?
    @State private var didAdd = false

    private var theme: AppTheme { themeManager.theme }

    var body: some View {
        ScrollView {
            if let comparison {
                content(comparison)
            } else {
                ProgressView().padding(.top, 60).frame(maxWidth: .infinity)
            }
        }
        .background(theme.bg.ignoresSafeArea())
        .scrollIndicators(.hidden)
        .navigationTitle("Price compare")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { addBar }
        .task { await load() }
    }

    @ViewBuilder
    private func content(_ d: ProductComparison) -> some View {
        let maxPrice = d.storePrices.map(\.price).max() ?? 1
        let minPrice = d.storePrices.map(\.price).min() ?? 0

        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(productName).font(.system(size: 26, weight: .heavy)).tracking(-0.5).foregroundStyle(theme.label)
                Text("\(d.category) · \(d.unitLabel)").font(.system(size: 14)).foregroundStyle(theme.secondary)
            }
            .padding(.top, 8)

            if let best = d.cheapestEntry { bestPriceHero(best, savings: d.potentialSavings) }

            SectionHeader(title: "Every store", theme: theme)
            GSCard(theme: theme, padding: 16) {
                VStack(spacing: 15) {
                    ForEach(Array(d.storePrices.enumerated()), id: \.element.id) { _, entry in
                        storeBar(entry, minPrice: minPrice, maxPrice: maxPrice)
                    }
                }
            }

            SectionHeader(title: "What you've paid", theme: theme)
            trendCard(d)

            premiumTeaser
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 20)
    }

    private func bestPriceHero(_ best: StorePriceEntry, savings: Double) -> some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.2))
                .frame(width: 52, height: 52)
                .overlay(Text(Store.monogram(for: best.storeName)).font(.system(size: 18, weight: .heavy)).foregroundStyle(.white))
            VStack(alignment: .leading, spacing: 2) {
                Text("Best price · \(best.storeName)").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
                Text(Money.string(best.price)).font(.gsMono(30, weight: .heavy)).tracking(-1).foregroundStyle(.white)
            }
            Spacer(minLength: 0)
            if savings > 0.001 {
                VStack(alignment: .trailing, spacing: 1) {
                    Text("−\(Money.string(savings))").font(.gsMono(20, weight: .heavy)).foregroundStyle(.white)
                    Text("vs you pay").font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
                }
            }
        }
        .padding(18)
        .background(LinearGradient(colors: [theme.accent, theme.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: theme.accent.opacity(0.27), radius: 18, y: 12)
    }

    private func storeBar(_ entry: StorePriceEntry, minPrice: Double, maxPrice: Double) -> some View {
        let span = (maxPrice - minPrice) == 0 ? 1 : (maxPrice - minPrice)
        let fraction = (entry.price - minPrice) / span * 0.62 + 0.30
        return HStack(spacing: 11) {
            storeBadge(entry, size: 30)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(entry.storeName).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(theme.label)
                    if entry.isCheapest { tag("CHEAPEST", fg: .white, bg: theme.accent) }
                    if entry.isYou { tag("YOU", fg: theme.secondary, bg: theme.fill) }
                    if let note = entry.note { Text("· \(note)").font(.system(size: 11)).foregroundStyle(theme.tertiary) }
                    Spacer(minLength: 0)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(theme.fill)
                        Capsule()
                            .fill(entry.isCheapest ? AnyShapeStyle(LinearGradient(colors: [theme.accent, theme.up], startPoint: .leading, endPoint: .trailing))
                                  : AnyShapeStyle(entry.isYou ? theme.tertiary : theme.quaternary))
                            .frame(width: geo.size.width * fraction)
                    }
                }
                .frame(height: 9)
            }
            Text(Money.string(entry.price))
                .font(.gsMono(15, weight: .bold))
                .foregroundStyle(entry.isCheapest ? theme.accent : theme.label)
                .frame(width: 56, alignment: .trailing)
        }
    }

    private func trendCard(_ d: ProductComparison) -> some View {
        GSCard(theme: theme, padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Your average").font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                        Text(Money.string(d.yourAveragePrice)).font(.gsMono(22, weight: .heavy)).foregroundStyle(theme.label)
                    }
                    Spacer()
                    if d.trend.count > 1 {
                        Sparkline(data: d.trend, width: 150, height: 48, color: theme.down, showFill: true)
                    }
                }
                if let best = d.cheapestPrice, d.yourAveragePrice - best > 0.001 {
                    (Text("Last \(d.trend.count) purchases · you tend to pay ")
                     + Text("\(Money.string(d.yourAveragePrice - best)) more").foregroundColor(theme.down).bold()
                     + Text(" than the cheapest option."))
                        .font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                }
            }
        }
    }

    private var premiumTeaser: some View {
        HStack(spacing: 10) {
            GSIcon(name: .lock, filled: true, size: 18).foregroundStyle(theme.gold)
            Text("Premium shows live prices & price-drop alerts").font(.system(size: 13, weight: .semibold)).foregroundStyle(theme.label)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(theme.gold.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var addBar: some View {
        GSButton(title: didAdd ? "Added to list" : "Add to shopping list",
                 icon: didAdd ? .check : .plus, variant: .primary, fullWidth: true, theme: theme) {
            addToList()
        }
        .disabled(didAdd)
        .padding(.horizontal, 18).padding(.top, 12).padding(.bottom, 12)
        .background(theme.bg)
    }

    private func tag(_ text: String, fg: Color, bg: Color) -> some View {
        Text(text).font(.system(size: 9.5, weight: .heavy)).foregroundStyle(fg)
            .padding(.horizontal, 6).padding(.vertical, 1)
            .background(bg).clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    @ViewBuilder
    private func storeBadge(_ entry: StorePriceEntry, size: CGFloat) -> some View {
        if let store = stores.first(where: { $0.id == entry.storeID }) {
            StoreBadgeView(store: store, size: size, radius: 9)
        } else {
            StoreCodeBadge(theme: theme, storeID: entry.storeID, code: entry.storeName, size: size)
        }
    }

    private func load() async {
        comparison = await env.priceService.comparison(for: productName, location: env.location.currentLocation, context: modelContext)
    }

    private func addToList() {
        guard let best = comparison?.cheapestEntry else { return }
        let store = stores.first { $0.id == best.storeID }
        modelContext.insert(ShoppingListItem(
            name: productName,
            quantityLabel: "1 ×",
            normalizedProductName: productName,
            category: comparison?.category ?? ProductCategory.other.rawValue,
            estimatedPrice: best.price,
            assignedStore: store,
            assignedStoreNameRaw: best.storeName
        ))
        withAnimation { didAdd = true }
    }
}
