import IslandCore
import SwiftUI

/// One pomodoro cycle: long pieces to focus, short ones to rest.
struct PomodoroTrack: View {
    var plan: Pomodoro.Plan
    /// Nothing is filled before the start.
    var step = -1
    /// How much of the current piece is over.
    var progress = 0.0
    /// Of the long pieces.
    var color = Color.islandTimer

    var body: some View {
        GeometryReader { geometry in
            let steps = plan.steps
            let gap = steps.count > 8 ? 3.0 : 4
            // Breaks would be too thin to see at their true length.
            let weights = steps.map { max(Double(plan.minutes(for: $0)), Double(plan.focus) * 0.3) }
            let unit = (geometry.size.width - gap * Double(steps.count - 1)) / weights.reduce(0, +)
            HStack(spacing: gap) {
                ForEach(steps.indices, id: \.self) { index in
                    let color = steps[index].isBreak ? steps[index].color : color
                    let filled = index < step ? 1 : index == step ? progress.clamped(to: 0...1) : 0
                    Capsule()
                        .fill(color.opacity(step < 0 ? 0.85 : 0.26))
                        .overlay(alignment: .leading) {
                            Rectangle()
                                .fill(color)
                                .scaleEffect(x: filled, anchor: .leading)
                                // Not for every second, which moves it less than anybody can see.
                                .animation(IslandMotion.control, value: step)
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
