import SwiftUI

/// The four tab destinations either side of the center scan button.
enum AppTab: String, CaseIterable {
    case home, insights, sage, list
}

/// Floating glass tab bar with a raised center scan button — mirrors `TabBar` in ui.jsx.
struct GlassTabBar: View {
    @Binding var selectedTab: AppTab
    let theme: AppTheme
    let onScan: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            tabButton(.home, icon: .house, label: "Home")
            tabButton(.insights, icon: .chart, label: "Insights")
            scanButton
            tabButton(.sage, icon: .sparkles, label: "Sage")
            tabButton(.list, icon: .list, label: "List")
        }
        .padding(.horizontal, 6)
        .frame(height: 64)
        .gsGlassEffect(cornerRadius: 30)
        .gsCardShadow(theme)
        .padding(.horizontal, 14)
    }

    private func tabButton(_ tab: AppTab, icon: GSIcon.Name, label: String) -> some View {
        let active = selectedTab == tab
        return Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 3) {
                GSIcon(name: icon, filled: active, size: 24, weight: active ? .bold : .regular)
                Text(label)
                    .font(.system(size: 10, weight: active ? .semibold : .medium))
                    .tracking(0.1)
            }
            .foregroundStyle(active ? theme.accent : theme.tertiary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }

    private var scanButton: some View {
        Button(action: onScan) {
            GSIcon(name: .scanFrame, size: 26, weight: .bold)
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(LinearGradient(colors: [theme.accent, theme.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(Circle())
                .shadow(color: theme.accent.opacity(0.4), radius: 12, y: 4)
                .offset(y: -2)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .gsPressScale()
    }
}
