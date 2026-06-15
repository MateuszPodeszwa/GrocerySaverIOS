import SwiftUI

/// Minimal line chart with optional area fill and an end-point dot —
/// mirrors `Sparkline` in ui.jsx.
struct Sparkline: View {
    let data: [Double]
    var width: CGFloat = 120
    var height: CGFloat = 38
    var color: Color
    var showFill: Bool = false
    var strokeWidth: CGFloat = 2.2

    var body: some View {
        let points = normalizedPoints()
        ZStack {
            if showFill, !points.isEmpty {
                areaPath(points)
                    .fill(LinearGradient(colors: [color.opacity(0.22), color.opacity(0)], startPoint: .top, endPoint: .bottom))
            }
            linePath(points)
                .stroke(color, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round, lineJoin: .round))
            if let last = points.last {
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
                    .position(last)
            }
        }
        .frame(width: width, height: height)
    }

    private func normalizedPoints() -> [CGPoint] {
        guard data.count > 1, let lo = data.min(), let hi = data.max() else { return [] }
        let range = (hi - lo == 0) ? 1 : (hi - lo)
        return data.enumerated().map { i, v in
            CGPoint(
                x: CGFloat(i) / CGFloat(data.count - 1) * width,
                y: height - 4 - CGFloat((v - lo) / range) * (height - 8)
            )
        }
    }

    private func linePath(_ points: [CGPoint]) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for p in points.dropFirst() { path.addLine(to: p) }
        }
    }

    private func areaPath(_ points: [CGPoint]) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for p in points.dropFirst() { path.addLine(to: p) }
            path.addLine(to: CGPoint(x: width, y: height))
            path.addLine(to: CGPoint(x: 0, y: height))
            path.closeSubpath()
        }
    }
}
