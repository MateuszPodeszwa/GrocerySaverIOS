import SwiftUI
import SwiftData
import Observation

/// Composition root: owns the long-lived services and hands them to views via
/// the SwiftUI environment. Centralizing construction here keeps views free of
/// `init` wiring and makes it trivial to substitute fakes in previews/tests (DIP).
@MainActor
@Observable
final class AppEnvironment {
    let theme: ThemeManager
    let location: LocationService
    let subscriptions: SubscriptionManager
    let auth: AuthenticationService
    let community: CommunityPriceRepository
    let priceService: PriceIntelligenceService
    let sage: SageAssistantService

    private let contributionService: CommunityContributionService

    init(
        theme: ThemeManager = ThemeManager(),
        location: LocationService = LocationService(),
        subscriptions: SubscriptionManager = SubscriptionManager(),
        auth: AuthenticationService = AuthenticationService(),
        community: CommunityPriceRepository = CloudKitCommunityPriceRepository()
    ) {
        self.theme = theme
        self.location = location
        self.subscriptions = subscriptions
        self.auth = auth
        self.community = community

        // Build the on-device pricing service with the community pool injected,
        // and share that exact instance with Sage so recipes price against the
        // same data the comparison screens use.
        var priceImpl = OnDevicePriceIntelligenceService()
        priceImpl.community = community
        self.priceService = priceImpl
        self.sage = OnDeviceSageAssistantService(priceService: priceImpl)
        self.contributionService = CommunityContributionService(repository: community)
    }

    /// A fresh scan coordinator wired with the shared services. Scans are
    /// one-shot flows, so each gets its own coordinator to track its own `phase`.
    /// - Parameter cloudAIAllowed: whether this user may use the cloud-AI parser
    ///   fallback right now (monthly allowance / Premium).
    func makeScanCoordinator(cloudAIAllowed: Bool) -> ReceiptScanCoordinator {
        ReceiptScanCoordinator(
            cloudAIAllowed: cloudAIAllowed,
            priceService: priceService,
            locationService: location,
            contributionService: contributionService
        )
    }

    /// Persists subscription entitlement onto the user's profile whenever it changes.
    func bindSubscriptions(to context: ModelContext) {
        subscriptions.entitlementDidChange = { isPremium in
            guard let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first else { return }
            profile.isPremium = isPremium
        }
    }

    /// Associates the signed-in Apple identity with the local profile, capturing
    /// the name/email Apple provides only on first sign-in.
    func bindAuthentication(to context: ModelContext) {
        auth.onSignIn = { userID, fullName, email in
            guard let profile = try? context.fetch(FetchDescriptor<UserProfile>()).first else { return }
            profile.appleUserID = userID
            if let email { profile.email = email }
            if let given = fullName?.givenName, !given.isEmpty { profile.displayName = given }
        }
    }
}
