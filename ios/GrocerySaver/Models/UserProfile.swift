import Foundation
import SwiftData

/// Singleton record of the signed-in user's subscription, gamification level,
/// and free-tier scan usage. `PersistenceController` ensures exactly one
/// instance exists, creating it (and seed badges) on first launch.
@Model
final class UserProfile {
    var id: UUID
    var displayName: String

    // MARK: Identity (Sign in with Apple)
    /// Stable, app-scoped user identifier from `ASAuthorizationAppleIDCredential.user`.
    /// Never the Apple ID itself; used only to associate this profile with the sign-in.
    var appleUserID: String?
    /// Email from the Apple credential (may be a private relay address). Optional —
    /// the user can decline to share it.
    var email: String?

    // MARK: Market
    /// ISO country code of the user's chosen `AppRegion`; pins currency and scopes
    /// community prices so currencies are never mixed.
    var regionCode: String

    // MARK: Subscription (mirrors `SubscriptionManager.isPremium`)
    var isPremium: Bool

    // MARK: Privacy consent (GDPR Art. 6/7 — explicit, revocable)
    /// Whether the user agreed to contribute anonymised price data to the
    /// community pool. Defaults to `false`; nothing is uploaded until granted.
    var hasConsentedToCommunitySharing: Bool
    /// Whether the user agreed to anonymous product-analytics collection.
    var analyticsConsentGranted: Bool
    /// When consent was last recorded, for audit/compliance.
    var consentUpdatedAt: Date?

    // MARK: Gamification
    var level: Int
    var levelName: String
    var nextLevelName: String
    /// 0...1 progress toward `nextLevelName`.
    var levelProgress: Double
    var streakWeeks: Int

    // MARK: Free-tier scan usage
    var scansThisMonth: Int
    var freeScanLimit: Int
    /// Cloud-AI receipt parses used this month (free tier is limited; Premium is unlimited).
    var cloudParsesThisMonth: Int = 0
    var cloudParseFreeLimit: Int = 10
    /// First-of-month date `scansThisMonth` is counting against; reset when the
    /// current month no longer matches.
    var scanPeriodAnchor: Date

    // MARK: Goals
    var monthlySavingsGoal: Double

    var hasCompletedOnboarding: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade)
    var badges: [UserBadge] = []

    init(
        id: UUID = UUID(),
        displayName: String = "there",
        appleUserID: String? = nil,
        email: String? = nil,
        regionCode: String = AppRegion.deviceDefault.code,
        isPremium: Bool = false,
        hasConsentedToCommunitySharing: Bool = false,
        analyticsConsentGranted: Bool = false,
        consentUpdatedAt: Date? = nil,
        level: Int = 1,
        levelName: String = "Smart Shopper",
        nextLevelName: String = "Bargain Pro",
        levelProgress: Double = 0,
        streakWeeks: Int = 0,
        scansThisMonth: Int = 0,
        freeScanLimit: Int = 5,
        scanPeriodAnchor: Date = .now,
        monthlySavingsGoal: Double = 60,
        hasCompletedOnboarding: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.displayName = displayName
        self.appleUserID = appleUserID
        self.email = email
        self.regionCode = regionCode
        self.isPremium = isPremium
        self.hasConsentedToCommunitySharing = hasConsentedToCommunitySharing
        self.analyticsConsentGranted = analyticsConsentGranted
        self.consentUpdatedAt = consentUpdatedAt
        self.level = level
        self.levelName = levelName
        self.nextLevelName = nextLevelName
        self.levelProgress = levelProgress
        self.streakWeeks = streakWeeks
        self.scansThisMonth = scansThisMonth
        self.freeScanLimit = freeScanLimit
        self.scanPeriodAnchor = scanPeriodAnchor
        self.monthlySavingsGoal = monthlySavingsGoal
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.createdAt = createdAt
    }

    var remainingFreeScans: Int { max(0, freeScanLimit - scansThisMonth) }
    var isOverFreeScanLimit: Bool { !isPremium && scansThisMonth >= freeScanLimit }

    /// The user's market (currency + locale + community scoping).
    var region: AppRegion { AppRegion.lookup(regionCode) ?? .deviceDefault }

    /// Resets the monthly free-scan counter when a new calendar month begins.
    /// Call before reading `isOverFreeScanLimit` or recording a scan so the
    /// free tier renews correctly without a server.
    func rolloverScanPeriodIfNeeded(now: Date = .now, calendar: Calendar = .current) {
        if !calendar.isDate(scanPeriodAnchor, equalTo: now, toGranularity: .month) {
            scansThisMonth = 0
            cloudParsesThisMonth = 0
            scanPeriodAnchor = now
        }
    }

    /// Whether the user may use the cloud-AI parser right now (everyone gets a
    /// monthly allowance; Premium is unlimited).
    var canUseCloudAI: Bool { isPremium || cloudParsesThisMonth < cloudParseFreeLimit }

    /// Records a consent change with an audit timestamp.
    func updateConsent(community: Bool? = nil, analytics: Bool? = nil, now: Date = .now) {
        if let community { hasConsentedToCommunitySharing = community }
        if let analytics { analyticsConsentGranted = analytics }
        consentUpdatedAt = now
    }
}

/// One badge's earned state for the user. Metadata (name/icon) lives in
/// `BadgeDefinition.all`, looked up by `badgeID`.
@Model
final class UserBadge {
    var id: UUID
    var badgeID: String
    var earnedAt: Date?

    init(id: UUID = UUID(), badgeID: String, earnedAt: Date? = nil) {
        self.id = id
        self.badgeID = badgeID
        self.earnedAt = earnedAt
    }

    var isEarned: Bool { earnedAt != nil }
}

/// Static catalog of badge metadata, keyed by the same ids used in `UserBadge.badgeID`.
struct BadgeDefinition: Identifiable {
    let id: String
    let name: String
    /// Matches a `GSIcon.Name` case name (e.g. "flame" → `.flame`).
    let iconName: String

    static let all: [BadgeDefinition] = [
        BadgeDefinition(id: "streak", name: "7-week streak", iconName: "flame"),
        BadgeDefinition(id: "switch", name: "First smart switch", iconName: "route"),
        BadgeDefinition(id: "fifty", name: "Saved $50 in a month", iconName: "star"),
        BadgeDefinition(id: "compare", name: "Compared 25 products", iconName: "chart"),
    ]

    static func lookup(_ id: String) -> BadgeDefinition? {
        all.first { $0.id == id }
    }
}

// MARK: - Derived stats (computed from `Receipt` history, not persisted)

/// One month's spend vs. savings for the History tab's bar chart (`STATS.months`).
struct MonthlySummary: Identifiable {
    var id: String { monthLabel }
    let monthLabel: String
    let totalSpend: Double
    let totalSaved: Double
}

/// A category's share of spend for the History tab's donut chart (`STATS.categories`).
struct CategorySpend: Identifiable {
    var id: String { category }
    let category: String
    let amount: Double
    /// 0...100, of total spend across all categories in the period.
    var percentage: Double
}
