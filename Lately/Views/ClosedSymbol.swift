import IslandCore
import SwiftUI

struct ClosedSymbol: View {
    var activity: Activity

    var body: some View {
        if activity.kind == .music {
            // The cover itself travels above all states.
            Color.clear
                .frame(width: 20, height: 20)
        } else if activity.kind.isCountdown, let start = activity.start, let deadline = activity.deadline {
            TimerRing(start: start, deadline: deadline, color: activity.kind.tint)
                .frame(width: 13, height: 13)
                .frame(width: 20, height: 20)
        } else {
            Image(systemName: activity.action == .resumeTimer ? "pause.fill" : activity.kind.symbol)
                .font(.islandBody)
                .foregroundStyle(activity.kind.tint)
                .symbolEffect(.wiggle, options: .repeat(.periodic(delay: 2)), isActive: activity.kind.isCalling && !IslandMotion.reduceMotion)
                .frame(width: 20, height: 20)
        }
    }
}

/// Moves in steps that are too small to see, so it needs no animation.
struct TimerRing: View {
    var start: Date
    var deadline: Date
    var color: Color

    var body: some View {
        TimelineView(CountdownSchedule(deadline: deadline, step: 5)) { context in
            let total = max(deadline.timeIntervalSince(start), 1)
            let left = min(max(deadline.timeIntervalSince(context.date) / total, 0), 1)
            Circle()
                .stroke(color.opacity(0.3), lineWidth: 2.5)
                .overlay {
                    Circle()
                        .trim(from: 0, to: left)
                        .stroke(color, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
        }
        .accessibilityHidden(true)
    }
}
