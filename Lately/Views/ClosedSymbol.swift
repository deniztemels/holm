import IslandCore
import SwiftUI

struct ClosedSymbol: View {
    var activity: Activity

    var body: some View {
        if activity.kind == .music {
            // The cover itself travels above all states.
            Color.clear
                .frame(width: 20, height: 20)
        } else if activity.kind == .timerRunning, let start = activity.start, let deadline = activity.deadline {
            TimerRing(start: start, deadline: deadline)
                .frame(width: 13, height: 13)
                .frame(width: 20, height: 20)
        } else {
            Image(systemName: activity.action == .resumeTimer ? "pause.fill" : activity.kind.symbol)
                .font(.islandBody)
                .foregroundStyle(activity.kind.tint)
                .frame(width: 20, height: 20)
        }
    }
}

/// Moves once a minute, like the number beside it.
struct TimerRing: View {
    var start: Date
    var deadline: Date

    var body: some View {
        TimelineView(CountdownSchedule(deadline: deadline, step: 60)) { context in
            let total = max(deadline.timeIntervalSince(start), 1)
            let left = min(max(deadline.timeIntervalSince(context.date) / total, 0), 1)
            Circle()
                .stroke(.controlFill(.hovered), lineWidth: 2)
                .overlay {
                    Circle()
                        .trim(from: 0, to: left)
                        .stroke(.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
        }
        .accessibilityHidden(true)
    }
}
