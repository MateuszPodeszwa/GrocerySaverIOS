import Foundation
import Vision
import CoreGraphics

/// One recognized line of text on a receipt photo.
struct RecognizedTextLine {
    let text: String
    let confidence: Float
    /// Normalized bounding box in Vision's coordinate space (origin bottom-left).
    let boundingBox: CGRect
}

/// On-device text recognition for receipt photos via `VNRecognizeTextRequest`.
struct ReceiptOCRService {
    /// Runs accurate, language-corrected text recognition on a (typically
    /// perspective-corrected) receipt image.
    func recognizeText(in image: CGImage) async throws -> [RecognizedTextLine] {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let lines = observations.compactMap { observation -> RecognizedTextLine? in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    return RecognizedTextLine(text: candidate.string, confidence: candidate.confidence, boundingBox: observation.boundingBox)
                }
                continuation.resume(returning: lines)
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    /// Joins recognized lines top-to-bottom into a single block of text for
    /// `ReceiptParsingService`, which expects roughly the layout order of a receipt.
    func plainText(from lines: [RecognizedTextLine]) -> String {
        lines
            .sorted { $0.boundingBox.midY > $1.boundingBox.midY } // Vision's Y axis is bottom-up
            .map(\.text)
            .joined(separator: "\n")
    }

    /// Average per-line confidence, used to set `Receipt.ocrConfidence`.
    func overallConfidence(of lines: [RecognizedTextLine]) -> Double {
        guard !lines.isEmpty else { return 0 }
        return lines.reduce(0) { $0 + Double($1.confidence) } / Double(lines.count)
    }
}
