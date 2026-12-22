import SwiftUI

struct PlaybackProgress: View {
    var elapsed: Double
    var duration: Double

    var body: some View {
        HStack(spacing: 10) {
            Text(Duration.seconds(elapsed), format: .time(pattern: .minuteSecond))
            Capsule()
                .fill(.white.opacity(0.2))
                .frame(height: 5)
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(.white.opacity(0.9))
                        .scaleEffect(x: elapsed / duration, anchor: .leading)
                }
                .clipShape(.capsule)
            Text(Duration.seconds(duration), format: .time(pattern: .minuteSecond))
        }
        .font(.callout)
        .monospacedDigit()
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Playback position")
    }
}
