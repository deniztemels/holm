import SwiftUI

/// Right from the first frame, because the number next to it is too. Later changes are animated.
struct ProgressRing: View {
    var value: Double
    var color: Color
    var lineWidth: Double
    var isAnimated = true

    var body: some View {
        Circle()
            .stroke(color.opacity(0.24), lineWidth: lineWidth)
            .overlay {
                Circle()
                    .trim(from: 0, to: clamped)
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(IslandMotion.reduceMotion || !isAnimated ? nil : .smooth(duration: 0.6), value: clamped)
            }
            .padding(lineWidth / 2)
            .accessibilityHidden(true)
    }

    private var clamped: Double { min(max(value, 0), 1) }
}
