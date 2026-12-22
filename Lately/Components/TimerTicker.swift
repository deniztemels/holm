import IslandCore
import SwiftUI

/// Redraws its content once a second while the timer runs, and never while it is paused.
struct TimerTicker<Content: View>: View {
    var timer: CountdownTimer
    @ViewBuilder var content: (TimeInterval) -> Content

    var body: some View {
        TimelineView(CountdownSchedule(deadline: timer.end ?? .distantPast, step: 1)) { context in
            content(timer.remaining(at: context.date))
        }
    }
}

/// Digits that roll over like on a Dynamic Island.
struct RollingClock: View {
    var remaining: TimeInterval
    var size: Double

    var body: some View {
        Text(RemainingTime.clock(remaining))
            .font(.system(size: size, weight: .medium, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            // Only a lack of width may shrink the digits.
            .frame(height: size * 1.2)
            .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText(countsDown: true))
            .animation(IslandMotion.reduceMotion ? nil : .snappy(duration: 0.35), value: Int(remaining.rounded(.up)))
    }
}

/// The ring empties around the button that pauses it.
struct TimerRingButton: View {
    var timer: CountdownTimer
    var remaining: TimeInterval
    var color: Color
    var size: Double
    /// Not where the traveling ring takes its place.
    var drawsRing = true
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
                .overlay { if drawsRing { ProgressRing(value: remaining / max(timer.duration, 1), color: color, lineWidth: size > 50 ? 5 : 3) } }
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
        .help(title)
        .keyboardReachable(in: .circle, action: action)
        .accessibilityLabel(title)
    }
}

/// One pomodoro cycle: long pieces to focus, short ones to rest.
struct PomodoroTrack: View {
    var plan: Pomodoro.Plan
    /// Nothing is filled before the start.
    var step = -1
    /// How much of the current piece is over.
    var progress = 0.0

    var body: some View {
        GeometryReader { geometry in
            let gap = 4.0
            let steps = Pomodoro.steps
            // Breaks would be too thin to see at their true length.
            let weights = steps.map { max(Double(plan.minutes(for: $0)), Double(plan.focus) * 0.3) }
            let unit = (geometry.size.width - gap * Double(steps.count - 1)) / weights.reduce(0, +)
            HStack(spacing: gap) {
                ForEach(steps.indices, id: \.self) { index in
                    let color = steps[index].color
                    let filled = index < step ? 1 : index == step ? min(max(progress, 0), 1) : 0
                    Capsule()
                        .fill(color.opacity(step < 0 ? 0.85 : 0.26))
                        .overlay(alignment: .leading) {
                            Rectangle()
                                .fill(color)
                                .scaleEffect(x: filled, anchor: .leading)
                                .animation(IslandMotion.control, value: filled)
                        }
                        .clipShape(.capsule)
                        .frame(width: weights[index] * unit)
                }
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}
