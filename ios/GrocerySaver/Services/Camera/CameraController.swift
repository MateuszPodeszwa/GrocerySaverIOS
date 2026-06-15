import AVFoundation
import CoreGraphics
import UIKit
import Observation

/// A photo captured by `CameraController`, ready for `ReceiptImageProcessor`.
struct CapturedPhoto: Identifiable {
    let id = UUID()
    let cgImage: CGImage
    /// JPEG data, persisted on the `Receipt` as a source image.
    let data: Data
}

/// Custom-UI camera for the receipt scan flow. Wraps an `AVCaptureSession`
/// with a single photo output; the session/capture pipeline lives on a private
/// queue while observable UI state stays on the main actor.
@MainActor
@Observable
final class CameraController {
    enum CameraError: Error { case notAuthorized, configurationFailed, captureFailed }

    private(set) var authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    private(set) var isConfigured = false
    private(set) var isRunning = false
    var isTorchOn = false { didSet { applyTorch() } }

    /// The session backing the SwiftUI preview layer. Mutated only on `sessionQueue`.
    nonisolated(unsafe) let session = AVCaptureSession()
    nonisolated(unsafe) private let photoOutput = AVCapturePhotoOutput()
    nonisolated(unsafe) private var device: AVCaptureDevice?
    nonisolated(unsafe) private var activeDelegate: PhotoCaptureDelegate?
    private let sessionQueue = DispatchQueue(label: "com.grocerysaver.camera.session")

    // MARK: Authorization

    /// Requests camera access if not yet determined; returns whether it's granted.
    func requestAccess() async -> Bool {
        switch authorizationStatus {
        case .authorized:
            return true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            authorizationStatus = granted ? .authorized : .denied
            return granted
        default:
            return false
        }
    }

    // MARK: Session lifecycle

    /// Builds the capture graph (back camera → photo output) once access is granted.
    func configure() async throws {
        guard !isConfigured else { return }
        guard await requestAccess() else { throw CameraError.notAuthorized }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            sessionQueue.async { [self] in
                do {
                    try buildSession()
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
        isConfigured = true
    }

    func start() {
        sessionQueue.async { [self] in
            guard !session.isRunning else { return }
            session.startRunning()
            Task { @MainActor in self.isRunning = true }
        }
    }

    func stop() {
        sessionQueue.async { [self] in
            guard session.isRunning else { return }
            session.stopRunning()
            Task { @MainActor in self.isRunning = false }
        }
    }

    // MARK: Capture

    func capturePhoto() async throws -> CapturedPhoto {
        guard isConfigured else { throw CameraError.captureFailed }

        let settings = AVCapturePhotoSettings()
        settings.flashMode = isTorchOn ? .on : .auto

        return try await withCheckedThrowingContinuation { continuation in
            let delegate = PhotoCaptureDelegate { [weak self] result in
                continuation.resume(with: result)
                self?.activeDelegate = nil
            }
            activeDelegate = delegate
            sessionQueue.async { [self] in
                photoOutput.capturePhoto(with: settings, delegate: delegate)
            }
        }
    }

    // MARK: Private

    private func buildSession() throws {
        session.beginConfiguration()
        session.sessionPreset = .photo
        defer { session.commitConfiguration() }

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else {
            throw CameraError.configurationFailed
        }
        session.addInput(input)
        device = camera

        guard session.canAddOutput(photoOutput) else { throw CameraError.configurationFailed }
        session.addOutput(photoOutput)
        photoOutput.maxPhotoQualityPrioritization = .quality
    }

    private func applyTorch() {
        sessionQueue.async { [self] in
            guard let device, device.hasTorch, (try? device.lockForConfiguration()) != nil else { return }
            device.torchMode = isTorchOn ? .on : .off
            device.unlockForConfiguration()
        }
    }
}

/// Bridges `AVCapturePhotoOutput`'s delegate callback to an async continuation.
private final class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (Result<CapturedPhoto, Error>) -> Void

    init(completion: @escaping (Result<CapturedPhoto, Error>) -> Void) {
        self.completion = completion
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error {
            completion(.failure(error))
            return
        }
        guard let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data)?.cgImage else {
            completion(.failure(CameraController.CameraError.captureFailed))
            return
        }
        completion(.success(CapturedPhoto(cgImage: image, data: data)))
    }
}
