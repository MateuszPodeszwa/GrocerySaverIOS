import SwiftUI
import SwiftData

/// Account & achievements screen — a feature not in the original prototype but
/// expected of a shippable app. Reached from the Home header avatar.
struct ProfileView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(\.dismiss) private var dismiss

    @Query private var profiles: [UserProfile]
    @Query(sort: \Receipt.date, order: .reverse) private var receipts: [Receipt]

    private var theme: AppTheme { themeManager.theme }
    private var profile: UserProfile? { profiles.first }

    var body: some View {
        NavigationStack {
            ScreenScroll(theme: theme, gradient: true, bottomInset: 40) {
                profileHeader
                statsRow
                SectionHeader(title: "Achievements", theme: theme, topPadding: 8)
                badgesGrid
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }.foregroundStyle(theme.accent)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { SettingsView() } label: {
                        GSIcon(name: .gear, size: 20).foregroundStyle(theme.label)
                    }
                }
            }
        }
    }

    private var profileHeader: some View {
        VStack(spacing: 12) {
            Circle()
                .fill(LinearGradient(colors: [theme.accent, theme.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 84, height: 84)
                .overlay(Text(String((profile?.displayName ?? "A").prefix(1))).font(.system(size: 34, weight: .heavy)).foregroundStyle(.white))
            VStack(spacing: 4) {
                Text(profile?.displayName ?? "there").font(.system(size: 24, weight: .heavy)).foregroundStyle(theme.label)
                if profile?.isPremium == true {
                    HStack(spacing: 5) {
                        GSIcon(name: .crown, filled: true, size: 13).foregroundStyle(theme.gold)
                        Text("Premium member").font(.system(size: 13, weight: .bold)).foregroundStyle(theme.gold)
                    }
                } else {
                    Text(profile?.levelName ?? "Smart Shopper").font(.system(size: 14, weight: .semibold)).foregroundStyle(theme.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8).padding(.bottom, 18)
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            MiniStatView(theme: theme, icon: .flame, tint: theme.warn, value: "\(profile?.streakWeeks ?? 0) wks", label: "Streak", filled: true)
            MiniStatView(theme: theme, icon: .trendDown, tint: theme.accent, value: Money.string(SavingsAnalytics.savedThisYear(receipts)), label: "Saved")
            MiniStatView(theme: theme, icon: .receipt, tint: Color(hex: "3A8DDE"), value: "\(receipts.count)", label: "Receipts")
        }
        .padding(.bottom, 8)
    }

    private var badgesGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(BadgeDefinition.all) { definition in
                badgeCard(definition)
            }
        }
    }

    private func badgeCard(_ definition: BadgeDefinition) -> some View {
        let earned = profile?.badges.first { $0.badgeID == definition.id }?.isEarned ?? false
        return GSCard(theme: theme, padding: 14) {
            HStack(spacing: 11) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(earned ? theme.accentSoft : theme.fill)
                    .frame(width: 42, height: 42)
                    .overlay(GSIcon(name: .badge(definition.iconName), filled: earned, size: 20).foregroundStyle(earned ? theme.accent : theme.tertiary))
                VStack(alignment: .leading, spacing: 2) {
                    Text(definition.name).font(.system(size: 13, weight: .bold)).foregroundStyle(earned ? theme.label : theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(earned ? "Earned" : "Locked").font(.system(size: 11, weight: .semibold)).foregroundStyle(earned ? theme.accent : theme.tertiary)
                }
                Spacer(minLength: 0)
            }
        }
        .opacity(earned ? 1 : 0.7)
    }
}

extension GSIcon.Name {
    /// Maps a `BadgeDefinition.iconName` string to an icon case.
    static func badge(_ name: String) -> GSIcon.Name {
        switch name {
        case "flame": return .flame
        case "route": return .route
        case "star": return .star
        case "chart": return .chart
        default: return .star
        }
    }
}
