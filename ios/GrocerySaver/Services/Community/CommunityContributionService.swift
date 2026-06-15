import Foundation
import CoreLocation

/// Orchestrates the privacy-preserving contribution pipeline (Facade):
/// consent check → GPS/store cross-verification → sanitisation → upload.
/// Keeping the steps behind one entry point means callers (the scan flow)
/// can't accidentally skip a privacy gate.
struct CommunityContributionService {
    let repository: CommunityPriceRepository
    var sanitizer = ReceiptSanitizer()
    var verifier = StoreLocationVerifier()

    enum Outcome: Equatable {
        case contributed(count: Int)
        case skippedNoConsent
        case skippedUnverified(distanceMeters: CLLocationDistance)
        case skippedInsufficientData
        case failed
    }

    /// Contributes a freshly-saved receipt's prices if — and only if — the user
    /// consented and the store location is verified against the GPS fix.
    /// `@MainActor` because it reads the `Receipt`; only `Sendable`
    /// `PriceObservation`s are then handed to the (nonisolated) repository.
    @MainActor
    @discardableResult
    func contributeIfEligible(
        receipt: Receipt,
        gpsLocation: CLLocation?,
        currencyCode: String = AppContext.currencyCode,
        consentGranted: Bool,
        now: Date = .now
    ) async -> Outcome {
        guard consentGranted else { return .skippedNoConsent }
        guard await repository.isAvailable() else { return .skippedInsufficientData }

        switch await verifier.verify(receipt: receipt, gpsLocation: gpsLocation) {
        case .insufficientData:
            return .skippedInsufficientData
        case .mismatch(let distance):
            return .skippedUnverified(distanceMeters: distance)
        case .verified:
            break
        }

        let regionCode = await RegionCode.from(coordinate: gpsLocation?.coordinate ?? receipt.store?.coordinate ?? .init())
        let observations = sanitizer.observations(from: receipt, regionCode: regionCode, currencyCode: currencyCode, now: now)
        guard !observations.isEmpty else { return .skippedInsufficientData }

        do {
            try await repository.contribute(observations)
            return .contributed(count: observations.count)
        } catch {
            return .failed
        }
    }
}
