import IslandCore
import SwiftUI

/// The ring empties around the button that pauses it.
struct TimerRingButton: View {
    var timer: CountdownTimer
    var remaining: TimeInterval
    var color: Color
    var size: Double
    var action: () -> Void
    @State private var isHovered = false

    private var title: String { timer.isPaused ? "Resume" : "Pause" }

    var body: some View {
        Button(action: action) {
            Image(systemName: timer.isPaused ? "play.fill" : "pause.fill")
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(color)
                .contentTransition(.symbolEffect(.replace))
                .animation(IslandMotion.control, value: timer.isPaused)
                .frame(width: size, height: size)
                .background(color.opacity(isHovered ? 0.34 : 0.2), in: .circle)
                .background(.black.opacity(0.55), in: .circle)
                .overlay { ProgressRing(value: remaining / max(timer.duration, 1), color: color, lineWidth: size > 50 ? 5 : 3, jump: timer.duration) }
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .help(title)
        .keyboardReachable(in: .circle, action: action)
        .accessibilityLabel(title)
    }
}
