import SwiftUI
import SwiftData

/// Gamified savings dashboard — the Home tab. Mirrors `screen-home.jsx`, with
/// every figure computed from real receipt history via `SavingsAnalytics`.
struct HomeView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Receipt.date, order: .reverse) private var receipts: [Receipt]
    @Query private var stores: [Store]
    @Query private var profiles: [UserProfile]

    @State private var switches: [SmartSwitchSuggestion] = []
    @State private var showingProfile = false

    private var theme: AppTheme { themeManager.theme }
    private var profile: UserProfile? { profiles.first }
    private var lookup: StoreLookup { StoreLookup(stores) }

    var body: some View {
        NavigationStack {
            ScreenScroll(theme: theme, gradient: true) {
                header
                heroCard
                goalCard
                freeScansCard
                switchesSection
                recentReceiptsSection
            }
            .navigationDestination(for: Receipt.self) { ReceiptDetailView(receipt: $0) }
            .navigationDestination(for: ProductRoute.self) { CompareDetailView(productName: $0.productName) }
        }
        .task(id: receipts.count) { await loadSwitches() }
        .sheet(isPresented: $showingProfile) { ProfileView() }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(greeting), \(profile?.displayName ?? "there")")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                Text("Your savings")
                    .font(.system(size: 30, weight: .heavy))
                    .tracking(-0.7)
                    .foregroundStyle(theme.label)
            }
            Spacer()
            HStack(spacing: 8) {
                GSIconButton(theme: theme, icon: theme.isDark ? .sun : .moon) { themeManager.toggle() }
                Button { showingProfile = true } label: {
                    Circle()
                        .fill(LinearGradient(colors: [theme.accent, theme.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 40, height: 40)
                        .overlay(Text(String((profile?.displayName ?? "A").prefix(1)))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Profile")
            }
        }
        .padding(.top, 6)
        .padding(.bottom, 14)
    }

    // MARK: Hero savings card

    private var heroCard: some View {
        GSCard(theme: theme, padding: 20) {
            VStack(spacing: 18) {
                HStack(spacing: 18) {
                    ProgressRing(progress: profile?.levelProgress ?? 0, size: 108, stroke: 11, color: theme.accent, track: theme.fill) {
                        VStack(spacing: 2) {
                            GSIcon(name: .leaf, size: 20).foregroundStyle(theme.accent)
                            Text("LV \(profile?.level ?? 1)")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(theme.accent)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Saved this year")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(theme.secondary)
                        Text(Money.string(SavingsAnalytics.savedThisYear(receipts)))
                            .font(.gsMono(36, weight: .heavy))
                            .tracking(-1)
                            .foregroundStyle(theme.label)
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)
                        levelPill
                    }
                    Spacer(minLength: 0)
                }
                miniStats
            }
        }
        .padding(.bottom, 14)
    }

    private var levelPill: some View {
        HStack(spacing: 4) {
            GSIcon(name: .arrowUp, size: 13, weight: .bold).foregroundStyle(theme.accent)
            Text("\(profile?.levelName ?? "Smart Shopper") · \(Int((profile?.levelProgress ?? 0) * 100))% to \(profile?.nextLevelName ?? "Bargain Pro")")
                .font(.system(size: 12.5, weight: .bold))
                .foregroundStyle(theme.accentText)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 9).padding(.vertical, 4)
        .background(theme.accentSoft)
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var miniStats: some View {
        HStack(spacing: 10) {
            MiniStatView(theme: theme, icon: .flame, tint: theme.warn, value: "\(profile?.streakWeeks ?? 0) wks", label: "Streak", filled: true)
            MiniStatView(theme: theme, icon: .calendar, tint: theme.accent, value: Money.string(SavingsAnalytics.savedThisMonth(receipts)), label: "This month")
            MiniStatView(theme: theme, icon: .receipt, tint: Color(hex: "3A8DDE"), value: "\(receipts.count)", label: "Receipts")
        }
    }

    // MARK: Monthly goal

    private var goalCard: some View {
        let saved = SavingsAnalytics.savedThisMonth(receipts)
        let goal = profile?.monthlySavingsGoal ?? 60
        let fraction = goal > 0 ? min(1, saved / goal) : 0
        return GSCard(theme: theme, padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(monthName) savings goal").font(.system(size: 15, weight: .bold)).foregroundStyle(theme.label)
                    Spacer()
                    Text("\(Money.string(saved)) / \(Money.string(goal))")
                        .font(.gsMono(14, weight: .bold)).foregroundStyle(theme.secondary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(theme.fill)
                        Capsule()
                            .fill(LinearGradient(colors: [theme.accent, theme.up], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * fraction)
                            .shadow(color: theme.accent.opacity(0.4), radius: 6)
                    }
                }
                .frame(height: 12)
                Text("\(Money.string(max(0, goal - saved))) to go — keep scanning to hit your goal 🎉")
                    .font(.system(size: 12.5)).foregroundStyle(theme.secondary)
            }
        }
        .padding(.bottom, 14)
    }

    // MARK: Free scans / upgrade

    @ViewBuilder
    private var freeScansCard: some View {
        if let profile, !profile.isPremium {
            GSCard(theme: theme, padding: 14, action: { appState.presentPaywall(.scanLimit) }) {
                HStack(spacing: 13) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [theme.gold, Color(hex: "C98A1E")], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 42, height: 42)
                        .overlay(GSIcon(name: .crown, filled: true, size: 22).foregroundStyle(.white))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(profile.scansThisMonth) of \(profile.freeScanLimit) free scans used")
                            .font(.system(size: 15, weight: .bold)).foregroundStyle(theme.label)
                        Text("Go Premium for unlimited scans & live prices")
                            .font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                    }
                    Spacer(minLength: 0)
                    Text("Upgrade")
                        .font(.system(size: 13, weight: .bold)).foregroundStyle(theme.accentText)
                        .padding(.horizontal, 13).padding(.vertical, 7)
                        .background(theme.accentSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            .padding(.bottom, 22)
        } else {
            Color.clear.frame(height: 8)
        }
    }

    // MARK: Smart switches

    @ViewBuilder
    private var switchesSection: some View {
        if !switches.isEmpty {
            SectionHeader(title: "Smart switches", actionTitle: "Insights", action: { appState.switchTo(.insights) }, theme: theme)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(switches) { suggestion in
                        NavigationLink(value: ProductRoute(productName: suggestion.productName)) {
                            switchCard(suggestion)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 4).padding(.vertical, 2).padding(.bottom, 8)
            }
            .padding(.horizontal, -18)
            .padding(.horizontal, 18)
        }
    }

    private func switchCard(_ s: SmartSwitchSuggestion) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 7) {
                storeBadge(s.fromStoreID, size: 30, radius: 9)
                GSIcon(name: .arrowRight, size: 16).foregroundStyle(theme.tertiary)
                storeBadge(s.toStoreID, size: 30, radius: 9)
            }
            .padding(.bottom, 12)
            Text(s.productName).font(.system(size: 15, weight: .bold)).foregroundStyle(theme.label).lineLimit(1)
            Text("You \(s.frequencyLabel)").font(.system(size: 12)).foregroundStyle(theme.secondary)
                .padding(.bottom, 10)
            HStack(spacing: 4) {
                GSIcon(name: .trendDown, size: 14, weight: .bold).foregroundStyle(theme.accent)
                Text("save \(Money.string(s.savingsPerItem))")
                    .font(.gsMono(13, weight: .heavy)).foregroundStyle(theme.accentText)
            }
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(theme.accentSoft)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .padding(15)
        .frame(width: 178, alignment: .leading)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .gsCardShadow(theme)
    }

    // MARK: Recent receipts

    @ViewBuilder
    private var recentReceiptsSection: some View {
        if !receipts.isEmpty {
            SectionHeader(title: "Recent receipts", actionTitle: "All", action: { appState.switchTo(.insights) }, theme: theme, topPadding: 22)
            GSCard(theme: theme, padding: 0) {
                VStack(spacing: 0) {
                    let recent = Array(receipts.prefix(4))
                    ForEach(Array(recent.enumerated()), id: \.element.id) { index, receipt in
                        NavigationLink(value: receipt) { receiptRow(receipt) }
                            .buttonStyle(.plain)
                        if index < recent.count - 1 {
                            Divider().background(theme.separator).padding(.leading, 68)
                        }
                    }
                }
            }
        }
    }

    private func receiptRow(_ receipt: Receipt) -> some View {
        HStack(spacing: 13) {
            badge(for: receipt, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(receipt.displayStoreName).font(.system(size: 16, weight: .semibold)).foregroundStyle(theme.label)
                Text("\(ReceiptDate.label(receipt.date)) · \(receipt.itemCount) items")
                    .font(.system(size: 12.5)).foregroundStyle(theme.secondary)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 2) {
                Text(Money.string(receipt.total)).font(.gsMono(16, weight: .bold)).foregroundStyle(theme.label)
                Text("saved \(Money.string(receipt.estimatedSavings))")
                    .font(.system(size: 12, weight: .bold)).foregroundStyle(theme.accent)
            }
        }
        .padding(.horizontal, 15).padding(.vertical, 13)
        .contentShape(Rectangle())
    }

    // MARK: Helpers

    @ViewBuilder
    private func storeBadge(_ id: StoreID, size: CGFloat, radius: CGFloat) -> some View {
        if let store = lookup[id] {
            StoreBadgeView(store: store, size: size, radius: radius)
        } else {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(BrandColor.store(id)).frame(width: size, height: size)
        }
    }

    @ViewBuilder
    private func badge(for receipt: Receipt, size: CGFloat) -> some View {
        if let store = receipt.store {
            StoreBadgeView(store: store, size: size)
        } else {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(theme.fillStrong).frame(width: size, height: size)
                .overlay(Text(Store.monogram(for: receipt.displayStoreName)).font(.system(size: size * 0.34, weight: .bold)).foregroundStyle(theme.secondary))
        }
    }

    private func loadSwitches() async {
        switches = await env.priceService.smartSwitches(limit: 6, context: modelContext)
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var monthName: String {
        let f = DateFormatter(); f.dateFormat = "LLLL"; return f.string(from: .now)
    }
}
