import IslandCore
import SwiftUI

/// Right from the first frame, because the number next to it is too. Later changes are animated.
struct ProgressRing: View {
    var value: Double
    var color: Color
    var lineWidth: Double
    /// Set for a ring that a clock empties. Only a change of this is animated then. A second moves the ring less than
    /// anybody can see, and easing into every single one would keep the island drawing without an end.
    var jump: Double?

    var body: some View {
        Circle()
            .stroke(color.opacity(0.24), lineWidth: lineWidth)
            .overlay {
                Circle()
                    .trim(from: 0, to: clamped)
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(IslandMotion.reduceMotion ? nil : .smooth(duration: 0.6), value: jump ?? clamped)
            }
            .padding(lineWidth / 2)
            .accessibilityHidden(true)
    }

    private var clamped: Double { value.clamped(to: 0...1) }
}
