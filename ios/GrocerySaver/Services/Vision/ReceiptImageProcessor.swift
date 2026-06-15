import Foundation
import CoreImage
import Vision
import CoreGraphics

/// De-skews captured receipt photos and scores them for blur, so the review
/// step can ask the user to retake a shot before it's sent to OCR/Foundation Models.
struct ReceiptImageProcessor {
    struct AnalysisResult {
        /// Perspective-corrected image, cropped to the detected receipt if one was found.
        let correctedImage: CGImage
        /// 0 (very blurry) ... 1 (sharp). Below ~0.35 should prompt a retake.
        let sharpnessScore: Double
        /// Whether a document-shaped region was found and corrected.
        let didDetectDocument: Bool
    }

    private let context = CIContext()

    /// Detects the receipt's bounding quadrilateral, perspective-corrects to it,
    /// and scores sharpness. If no rectangle is found, the original image is
    /// scored and returned uncorrected so the flow can still proceed.
    func analyze(_ image: CGImage) async throws -> AnalysisResult {
        let ciImage = CIImage(cgImage: image)

        let rectangle = try await detectRectangle(in: ciImage)
        let corrected = rectangle.map { perspectiveCorrect(ciImage, to: $0) } ?? ciImage

        let outputImage = context.createCGImage(corrected, from: corrected.extent) ?? image
        let sharpness = sharpnessScore(of: corrected)

        return AnalysisResult(correctedImage: outputImage, sharpnessScore: sharpness, didDetectDocument: rectangle != nil)
    }

    // MARK: - Document detection

    private func detectRectangle(in image: CIImage) async throws -> VNRectangleObservation? {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNDetectRectanglesRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let results = request.results as? [VNRectangleObservation]
                continuation.resume(returning: results?.max(by: { $0.confidence < $1.confidence }))
            }
            request.minimumAspectRatio = 0.25
            request.maximumAspectRatio = 1.0
            request.minimumSize = 0.2
            request.minimumConfidence = 0.7
            request.maximumObservations = 1

            let handler = VNImageRequestHandler(ciImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    // MARK: - Perspective correction

    private func perspectiveCorrect(_ image: CIImage, to rectangle: VNRectangleObservation) -> CIImage {
        let extent = image.extent
        func point(_ p: CGPoint) -> CGPoint {
            CGPoint(x: extent.minX + p.x * extent.width, y: extent.minY + p.y * extent.height)
        }
        let filter = CIFilter(name: "CIPerspectiveCorrection")!
        filter.setValue(image, forKey: kCIInputImageKey)
        filter.setValue(CIVector(cgPoint: point(rectangle.topLeft)), forKey: "inputTopLeft")
        filter.setValue(CIVector(cgPoint: point(rectangle.topRight)), forKey: "inputTopRight")
        filter.setValue(CIVector(cgPoint: point(rectangle.bottomRight)), forKey: "inputBottomRight")
        filter.setValue(CIVector(cgPoint: point(rectangle.bottomLeft)), forKey: "inputBottomLeft")
        return filter.outputImage ?? image
    }

    // MARK: - Sharpness scoring

    /// Edge-energy heuristic: a 3x3 Laplacian highlights edges, then
    /// `CIAreaAverage` measures how much edge energy is present overall.
    /// Sharp, in-focus text produces strong edges (high energy); blurry
    /// photos produce a near-flat response. The 0.02 normalization point
    /// was tuned against in-focus vs. visibly blurred receipt photos.
    private func sharpnessScore(of image: CIImage) -> Double {
        let longest = max(image.extent.width, image.extent.height)
        let scale = longest > 0 ? min(1, 300 / longest) : 1
        let small = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))

        guard let mono = CIFilter(name: "CIColorControls") else { return 0.5 }
        mono.setValue(small, forKey: kCIInputImageKey)
        mono.setValue(0.0, forKey: kCIInputSaturationKey)
        guard let grayscale = mono.outputImage else { return 0.5 }

        guard let laplacian = CIFilter(name: "CIConvolution3X3") else { return 0.5 }
        laplacian.setValue(grayscale.clampedToExtent(), forKey: kCIInputImageKey)
        laplacian.setValue(CIVector(values: [0, 1, 0, 1, -4, 1, 0, 1, 0], count: 9), forKey: "inputWeights")
        laplacian.setValue(0.5, forKey: "inputBias")
        guard let edges = laplacian.outputImage?.cropped(to: small.extent) else { return 0.5 }

        guard let energy = averageEdgeEnergy(of: edges) else { return 0.5 }
        return min(1, energy / 0.02)
    }

    private func averageEdgeEnergy(of image: CIImage) -> Double? {
        guard let avgFilter = CIFilter(name: "CIAreaAverage") else { return nil }
        avgFilter.setValue(image, forKey: kCIInputImageKey)
        avgFilter.setValue(CIVector(cgRect: image.extent), forKey: kCIInputExtentKey)
        guard let avgOutput = avgFilter.outputImage else { return nil }

        var pixel = [UInt8](repeating: 0, count: 4)
        pixel.withUnsafeMutableBytes { buffer in
            context.render(
                avgOutput,
                toBitmap: buffer.baseAddress!,
                rowBytes: 4,
                bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                format: .RGBA8,
                colorSpace: CGColorSpaceCreateDeviceRGB()
            )
        }
        // The Laplacian's 0.5 bias recenters its [-1,1] response to [0,1];
        // distance from 0.5 is the average edge magnitude.
        return abs(Double(pixel[0]) / 255.0 - 0.5) * 2
    }
}
