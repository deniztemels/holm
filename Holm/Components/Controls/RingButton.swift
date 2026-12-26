import IslandCore
import SwiftUI

/// The ring of a clock around the button that pauses it.
struct RingButton: View {
    var isPaused: Bool
    var title: String
    var value: Double
    /// See `ProgressRing`.
    var jump: Double
    var color: Color
    var size: Double
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: isPaused ? "play.fill" : "pause.fill")
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(color)
                .contentTransition(.symbolEffect(.replace))
                .animation(IslandMotion.control, value: isPaused)
                .frame(width: size, height: size)
                .background(color.opacity(isHovered ? 0.34 : 0.2), in: .circle)
                .background(.black.opacity(0.55), in: .circle)
                .overlay { ProgressRing(value: value, color: color, lineWidth: size > 50 ? 5 : 3, jump: jump) }
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .help(title)
        .keyboardReachable(in: .circle, action: action)
        .accessibilityLabel(title)
    }
}

extension RingButton {
    /// Empties while the timer runs.
    init(timer: CountdownTimer, remaining: TimeInterval, color: Color, size: Double, action: @escaping () -> Void) {
        self.init(
            isPaused: timer.isPaused, title: timer.isPaused ? "Resume" : "Pause", value: remaining / max(timer.duration, 1), jump: timer.duration,
            color: color, size: size, action: action
        )
    }
}
