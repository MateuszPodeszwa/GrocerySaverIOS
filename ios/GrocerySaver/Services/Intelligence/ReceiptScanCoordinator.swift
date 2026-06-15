import Foundation
import SwiftData
import CoreLocation
import Observation

/// Orchestrates the end-to-end scan pipeline so the scan screens stay thin:
/// captured photos → de-skew & sharpness (`ReceiptImageProcessor`) →
/// text recognition (`ReceiptOCRService`) → structured parse
/// (`ReceiptTextParsing`) → store matching (`LocationService`) →
/// savings estimate (`PriceIntelligenceService`).
///
/// Dependencies are injected (DIP) so each stage can be tested or swapped; the
/// `phase` drives the Analyzing screen's progress copy.
@MainActor
@Observable
final class ReceiptScanCoordinator {
    enum Phase: Equatable {
        case idle
        case processingImages
        case recognizingText
        case understanding
        case comparing
        case finished
        case failed(String)

        var statusText: String {
            switch self {
            case .idle: return ""
            case .processingImages: return "Cleaning up your photo…"
            case .recognizingText: return "Reading the receipt…"
            case .understanding: return "Understanding items…"
            case .comparing: return "Comparing prices…"
            case .finished: return "Done"
            case .failed(let message): return message
            }
        }
    }

    private(set) var phase: Phase = .idle

    /// GPS fix captured at scan time, reused to verify the store before contributing.
    private(set) var scanLocation: CLLocation?
    /// Store resolved via Apple Maps when the receipt's store isn't in the DB yet.
    private(set) var resolvedStore: ResolvedStore?
    private let storeResolver = StoreResolver()

    /// Set when the cloud-AI parser was used, so `save` can bill the allowance.
    private(set) var usedCloudAI = false

    private let imageProcessor: ReceiptImageProcessor
    private let ocrService: ReceiptOCRService
    private let foundationParser: ReceiptTextParsing
    private let cloudParser: ReceiptTextParsing
    private let heuristicParser: ReceiptTextParsing
    private let cloudAIAllowed: Bool
    private let priceService: PriceIntelligenceService
    private let locationService: LocationService?
    private let contributionService: CommunityContributionService?

    init(
        imageProcessor: ReceiptImageProcessor = ReceiptImageProcessor(),
        ocrService: ReceiptOCRService = ReceiptOCRService(),
        foundationParser: ReceiptTextParsing = ReceiptParsingService(),
        cloudParser: ReceiptTextParsing = CloudAIReceiptParser(),
        heuristicParser: ReceiptTextParsing = HeuristicReceiptParser(),
        cloudAIAllowed: Bool = false,
        priceService: PriceIntelligenceService = OnDevicePriceIntelligenceService(),
        locationService: LocationService? = nil,
        contributionService: CommunityContributionService? = nil
    ) {
        self.imageProcessor = imageProcessor
        self.ocrService = ocrService
        self.foundationParser = foundationParser
        self.cloudParser = cloudParser
        self.heuristicParser = heuristicParser
        self.cloudAIAllowed = cloudAIAllowed
        self.priceService = priceService
        self.locationService = locationService
        self.contributionService = contributionService
    }

    /// Picks the parsing strategy: on-device Apple Intelligence first; cloud AI
    /// (Anthropic/OpenAI/Gemini) when on-device is unavailable and the user is
    /// allowed and it's configured; heuristic regex as the always-available floor.
    private func selectedParser() -> ReceiptTextParsing {
        if foundationParser.isAvailable { return foundationParser }
        if cloudAIAllowed && cloudParser.isAvailable {
            usedCloudAI = true
            return cloudParser
        }
        return heuristicParser
    }

    /// Runs the full pipeline and returns an **un-inserted** `Receipt` for the
    /// Scan Result screen to confirm. Call `save(_:context:profile:)` to persist.
    func scan(photos: [CapturedPhoto], location: CLLocation?, context: ModelContext) async throws -> Receipt {
        guard !photos.isEmpty else { throw ScanError.noPhotos }
        scanLocation = location
        usedCloudAI = false

        phase = .processingImages
        var recognizedText: [String] = []
        var confidences: [Double] = []

        for photo in photos {
            let analysis = try await imageProcessor.analyze(photo.cgImage)
            phase = .recognizingText
            let lines = try await ocrService.recognizeText(in: analysis.correctedImage)
            recognizedText.append(ocrService.plainText(from: lines))
            confidences.append(ocrService.overallConfidence(of: lines))
        }

        phase = .understanding
        let combinedText = recognizedText.joined(separator: "\n")
        let parsed = try await selectedParser().parse(ocrText: combinedText)

        let stores = (try? context.fetch(FetchDescriptor<Store>())) ?? []
        let store = matchStore(parsedName: parsed.storeName, location: location, stores: stores)

        // If we don't know this store, resolve it via Apple Maps so the receipt
        // gets the store's true coordinates (works even when scanning from home)
        // and we can add it to the DB on save. Also confirms the named chain
        // actually exists near here.
        resolvedStore = store == nil ? await storeResolver.resolve(name: parsed.storeName, near: location?.coordinate) : nil

        let storeCoordinate = store?.coordinate ?? resolvedStore?.coordinate ?? location?.coordinate
        let confidence = confidences.isEmpty ? 1 : confidences.reduce(0, +) / Double(confidences.count)

        let receipt = parsed.makeReceipt(
            store: store,
            locationLabel: resolvedStore?.address ?? locationLabel(for: location, store: store),
            latitude: storeCoordinate?.latitude,
            longitude: storeCoordinate?.longitude,
            ocrConfidence: confidence,
            sourceImages: photos.map(\.data)
        )

        phase = .comparing
        receipt.estimatedSavings = await estimateSavings(for: receipt, location: location, context: context)

        phase = .finished
        return receipt
    }

    /// Persists a confirmed receipt: inserts it, records a price observation per
    /// line item (feeding future comparisons), and increments the scan counter.
    func save(_ receipt: Receipt, context: ModelContext, profile: UserProfile) {
        // Add a newly-discovered store to the DB (deduping against existing ones)
        // so it appears in comparisons and the store finder going forward.
        if receipt.store == nil {
            receipt.store = findOrCreateStore(for: receipt, context: context)
        }
        context.insert(receipt)
        for line in receipt.lines {
            priceService.recordPurchase(
                productName: line.normalizedProductName,
                category: line.category,
                unitLabel: line.quantityLabel,
                store: receipt.store,
                storeNameRaw: receipt.displayStoreName,
                price: line.price,
                date: receipt.date,
                isPromotional: line.isPromotional,
                context: context
            )
        }
        profile.rolloverScanPeriodIfNeeded()
        profile.scansThisMonth += 1
        if usedCloudAI { profile.cloudParsesThisMonth += 1 }
    }

    /// Contributes the saved receipt's prices to the community pool if the user
    /// consented and the store location verifies. Safe to call fire-and-forget;
    /// it self-gates on every privacy check.
    @discardableResult
    func contribute(_ receipt: Receipt, consentGranted: Bool) async -> CommunityContributionService.Outcome {
        guard let contributionService else { return .skippedNoConsent }
        return await contributionService.contributeIfEligible(
            receipt: receipt,
            gpsLocation: scanLocation,
            consentGranted: consentGranted
        )
    }

    // MARK: - Helpers

    /// Reuses an existing store at the same name+location, else creates one from
    /// the resolved Apple Maps result (or the raw receipt data as a fallback).
    private func findOrCreateStore(for receipt: Receipt, context: ModelContext) -> Store {
        let name = resolvedStore?.name ?? receipt.storeNameRaw
        let coordinate = receipt.store?.coordinate
            ?? resolvedStore?.coordinate
            ?? receipt.latitude.flatMap { lat in receipt.longitude.map { CLLocationCoordinate2D(latitude: lat, longitude: $0) } }

        let existing = (try? context.fetch(FetchDescriptor<Store>())) ?? []
        if let match = existing.first(where: { store in
            store.name.caseInsensitiveCompare(name) == .orderedSame &&
            Self.sameLocation(store.coordinate, coordinate)
        }) {
            return match
        }

        let store = Store(
            name: name,
            shortCode: Store.monogram(for: name),
            area: receipt.locationLabel,
            addressLine: resolvedStore?.address ?? receipt.locationLabel,
            latitude: coordinate?.latitude,
            longitude: coordinate?.longitude
        )
        context.insert(store)
        return store
    }

    /// Two coordinates are "the same store" if within ~150 m (or both unknown).
    private static func sameLocation(_ a: CLLocationCoordinate2D?, _ b: CLLocationCoordinate2D?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        return CLLocation(latitude: a.latitude, longitude: a.longitude)
            .distance(from: CLLocation(latitude: b.latitude, longitude: b.longitude)) < 150
    }

    private func estimateSavings(for receipt: Receipt, location: CLLocation?, context: ModelContext) async -> Double {
        var total = 0.0
        for line in receipt.lines {
            guard let comparison = await priceService.comparison(for: line.normalizedProductName, location: location, context: context),
                  let cheapest = comparison.cheapestPrice else { continue }
            total += max(0, line.price - cheapest)
        }
        return total
    }

    private func matchStore(parsedName: String, location: CLLocation?, stores: [Store]) -> Store? {
        if let location, let nearest = locationService?.nearestStore(to: location, among: stores) {
            return nearest
        }
        guard !parsedName.isEmpty else { return nil }
        return stores.first { $0.name.caseInsensitiveCompare(parsedName) == .orderedSame }
            ?? stores.first { parsedName.localizedCaseInsensitiveContains($0.name) }
    }

    private func locationLabel(for location: CLLocation?, store: Store?) -> String {
        if let label = locationService?.placemarkLabel, !label.isEmpty { return label }
        if let store { return store.area }
        return "Unknown location"
    }

    enum ScanError: Error { case noPhotos }
}
