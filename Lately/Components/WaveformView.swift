import SwiftUI

struct WaveformView: View {
    var colors: [Color]
    var isPlaying: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15, paused: !isPlaying || reduceMotion)) { timeline in
            WaveformShape(phase: timeline.date.timeIntervalSinceReferenceDate, isActive: isPlaying)
                .fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
        }
        .accessibilityHidden(true)
    }
}
