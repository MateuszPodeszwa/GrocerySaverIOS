import SwiftUI
import SwiftData

/// Top-level view: gates onboarding, hosts the tab shell, and owns the modal
/// scan and paywall flows.
struct RootView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @Query private var profiles: [UserProfile]

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        Group {
            switch env.auth.state {
            case .unknown:
                LaunchView()
            case .signedOut, .signedIn:
                if profile?.hasCompletedOnboarding != true {
                    OnboardingView()
                } else if !env.auth.isSignedIn {
                    SignInView()
                } else {
                    MainShellView()
                }
            }
        }
        .preferredColorScheme(themeManager.mode.colorScheme)
        .task { await bootstrap() }
    }

    private func bootstrap() async {
        env.bindSubscriptions(to: modelContext)
        env.bindAuthentication(to: modelContext)
        // Pin the display currency to the user's region before any prices render.
        if let profile { AppContext.configure(region: profile.region) }
        env.location.requestAuthorization()
        await env.auth.restoreSession()
        await env.subscriptions.loadProducts()
    }
}

/// Minimal launch placeholder shown while the stored Apple credential is being
/// re-validated, to avoid a flash of the sign-in screen for returning users.
private struct LaunchView: View {
    @Environment(ThemeManager.self) private var themeManager
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "0C7C41"), Color(hex: "063B20")], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            AppMark(size: 92, radius: 22)
        }
    }
}

/// The persistent tab shell: a tab's content fills the screen with the custom
/// `GlassTabBar` floating over it, matching the prototype's bottom bar.
struct MainShellView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @Query private var profiles: [UserProfile]

    private var theme: AppTheme { themeManager.theme }
    private var profile: UserProfile? { profiles.first }

    var body: some View {
        @Bindable var appState = appState

        ZStack(alignment: .bottom) {
            theme.bg.ignoresSafeArea()

            selectedScreen
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            GlassTabBar(
                selectedTab: $appState.selectedTab,
                theme: theme,
                onScan: handleScanTap
            )
            .padding(.horizontal, 18)
            .padding(.bottom, 6)
        }
        .fullScreenCover(isPresented: $appState.isPresentingScan) {
            ScanFlowView()
        }
        .sheet(item: $appState.paywall) { trigger in
            PaywallView(trigger: trigger)
        }
    }

    @ViewBuilder
    private var selectedScreen: some View {
        switch appState.selectedTab {
        case .home: HomeView()
        case .insights: InsightsView()
        case .sage: SageChatView()
        case .list: ShoppingListView()
        }
    }

    /// Enforces the free-scan limit before opening the camera (renewing the
    /// monthly allowance first so a new month resets it).
    private func handleScanTap() {
        profile?.rolloverScanPeriodIfNeeded()
        if let profile, profile.isOverFreeScanLimit, !profile.isPremium {
            appState.presentPaywall(.scanLimit)
        } else {
            appState.presentScan()
        }
    }
}
