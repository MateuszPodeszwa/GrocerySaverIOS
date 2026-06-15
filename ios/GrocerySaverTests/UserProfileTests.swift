import XCTest
@testable import GrocerySaver

final class UserProfileTests: XCTestCase {
    private let calendar = Calendar.current

    func testScanCountResetsOnNewMonth() {
        let profile = UserProfile(scansThisMonth: 4)
        profile.scanPeriodAnchor = calendar.date(byAdding: .month, value: -1, to: .now)!

        profile.rolloverScanPeriodIfNeeded()

        XCTAssertEqual(profile.scansThisMonth, 0)
        XCTAssertTrue(calendar.isDate(profile.scanPeriodAnchor, equalTo: .now, toGranularity: .month))
    }

    func testScanCountUnchangedWithinSameMonth() {
        let profile = UserProfile(scansThisMonth: 3)
        profile.scanPeriodAnchor = .now
        profile.rolloverScanPeriodIfNeeded()
        XCTAssertEqual(profile.scansThisMonth, 3)
    }

    func testFreeScanLimitGate() {
        let profile = UserProfile(scansThisMonth: 5, freeScanLimit: 5)
        XCTAssertTrue(profile.isOverFreeScanLimit)
        profile.isPremium = true
        XCTAssertFalse(profile.isOverFreeScanLimit)
    }

    func testConsentRecordsTimestamp() {
        let profile = UserProfile()
        XCTAssertNil(profile.consentUpdatedAt)
        profile.updateConsent(community: true)
        XCTAssertTrue(profile.hasConsentedToCommunitySharing)
        XCTAssertNotNil(profile.consentUpdatedAt)
    }
}
