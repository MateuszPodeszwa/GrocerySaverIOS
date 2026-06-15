import SwiftUI
import Observation

/// App-wide navigation state for the tab shell and the modal flows (scan,
/// paywall). Screen-local navigation stays inside each tab's `NavigationStack`;
/// this only tracks what the root shell presents.
@MainActor
@Observable
final class AppState {
    var selectedTab: AppTab = .home

    /// Full-screen receipt scan flow (camera → review → analyzing → result).
    var isPresentingScan = false

    /// Premium paywall, with the reason it was triggered (for analytics/copy).
    var paywall: PaywallTrigger?

    enum PaywallTrigger: Identifiable {
        case scanLimit
        case livePrices
        case manual

        var id: String {
            switch self {
            case .scanLimit: return "scanLimit"
            case .livePrices: return "livePrices"
            case .manual: return "manual"
            }
        }
    }

    func presentScan() { isPresentingScan = true }
    func presentPaywall(_ trigger: PaywallTrigger) { paywall = trigger }
    func switchTo(_ tab: AppTab) { selectedTab = tab }
}
