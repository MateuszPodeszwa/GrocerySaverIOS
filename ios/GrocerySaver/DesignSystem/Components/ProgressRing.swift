import SwiftUI

/// Circular progress indicator with centered content — mirrors `Ring` in ui.jsx.
struct ProgressRing<Content: View>: View {
    let progress: Double
    var size: CGFloat = 120
    var stroke: CGFloat = 12
    var color: Color
    var track: Color
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            Circle()
                .stroke(track, lineWidth: stroke)
            Circle()
                .trim(from: 0, to: max(0, min(1, progress)))
                .stroke(color, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 1), value: progress)
            content()
        }
        .frame(width: size, height: size)
    }
}
