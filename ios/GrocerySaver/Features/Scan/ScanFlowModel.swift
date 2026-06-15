import SwiftUI
import SwiftData
import CoreLocation
import Observation

/// Drives the receipt scan flow's state machine and owns the camera + scan
/// pipeline. Views bind to it; all capture/analysis logic lives here (SRP).
@MainActor
@Observable
final class ScanFlowModel {
    enum Stage { case camera, review, analyzing, result, saved }

    var stage: Stage = .camera
    let camera = CameraController()
    var photos: [CapturedPhoto] = []
    var blurryPhotoIDs: Set<UUID> = []
    var isFlashing = false
    var isCapturing = false
    var cameraUnavailable = false

    /// Parsed receipt produced by the pipeline, shown on the result stage.
    var receipt: Receipt?
    var errorMessage: String?

    private let processor = ReceiptImageProcessor()
    private(set) var coordinator: ReceiptScanCoordinator?
    /// Sharpness threshold below which a photo is flagged for retake.
    private let blurThreshold = 0.35

    var anyBlurry: Bool { !blurryPhotoIDs.isEmpty }

    func attach(_ coordinator: ReceiptScanCoordinator) {
        if self.coordinator == nil { self.coordinator = coordinator }
    }

    // MARK: Camera

    func startCamera() async {
        do {
            try await camera.configure()
            camera.start()
        } catch {
            cameraUnavailable = true
        }
    }

    func stopCamera() { camera.stop() }

    func capture() async {
        guard !isCapturing else { return }
        isCapturing = true
        defer { isCapturing = false }
        withAnimation(.easeOut(duration: 0.05)) { isFlashing = true }
        defer { withAnimation(.easeIn(duration: 0.2)) { isFlashing = false } }
        if let photo = try? await camera.capturePhoto() {
            photos.append(photo)
        }
    }

    /// Adds a photo imported from the library (camera fallback / long receipts).
    func add(_ photo: CapturedPhoto) { photos.append(photo) }

    func removePhoto(_ id: UUID) {
        photos.removeAll { $0.id == id }
        blurryPhotoIDs.remove(id)
    }

    // MARK: Review

    func goToReview() async {
        camera.stop()
        stage = .review
        await assessSharpness()
    }

    /// Flags blurry shots before the user commits to analysis.
    func assessSharpness() async {
        for photo in photos where !blurryPhotoIDs.contains(photo.id) {
            if let result = try? await processor.analyze(photo.cgImage), result.sharpnessScore < blurThreshold {
                blurryPhotoIDs.insert(photo.id)
            }
        }
    }

    // MARK: Analyze

    func analyze(location: CLLocation?, context: ModelContext) async {
        guard let coordinator else { return }
        stage = .analyzing
        do {
            receipt = try await coordinator.scan(photos: photos, location: location, context: context)
            stage = .result
        } catch {
            errorMessage = "We couldn't read that receipt. Try retaking the photos in better light."
            stage = .review
        }
    }

    /// Maps the coordinator's fine-grained phase onto the 4 displayed steps.
    var analyzeStepIndex: Int {
        switch coordinator?.phase {
        case .processingImages: return 0
        case .recognizingText: return 1
        case .understanding: return 2
        case .comparing: return 3
        case .finished: return 4
        default: return 0
        }
    }

    // MARK: Save

    func save(context: ModelContext, profile: UserProfile?) {
        guard let coordinator, let receipt, let profile else { return }
        coordinator.save(receipt, context: context, profile: profile)
        awardScanPoints(profile)

        // Fire-and-forget community contribution; self-gates on consent + store
        // location verification, so it's safe to launch without blocking the UI.
        let consent = profile.hasConsentedToCommunitySharing
        Task { await coordinator.contribute(receipt, consentGranted: consent) }

        stage = .saved
    }

    private func awardScanPoints(_ profile: UserProfile) {
        // Light-touch gamification: nudge level progress on each saved scan.
        profile.levelProgress = min(1, profile.levelProgress + 0.04)
    }
}
