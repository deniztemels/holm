import IslandCore
import SwiftUI

struct ClosedText: View {
    var activity: Activity
    /// Beside a camera housing there is no room for seconds.
    var isNarrow = false

    var body: some View {
        if let deadline = activity.deadline {
            let isTicking = activity.kind.isCountdown && !isNarrow
            TimelineView(CountdownSchedule(deadline: deadline, step: isTicking ? 1 : 60)) { context in
                let text = isTicking
                    ? RemainingTime.ticking(deadline.timeIntervalSince(context.date))
                    : RemainingTime.compact(until: deadline, from: context.date)
                Text(text)
                    .monospacedDigit()
                    .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText(countsDown: true))
                    .animation(IslandMotion.reduceMotion ? nil : .snappy(duration: 0.3), value: text)
            }
            .font(.islandBody)
            .foregroundStyle(activity.kind.tint)
        } else if let badge = activity.badge {
            Text(badge)
                .monospacedDigit()
                .font(.islandBody)
                .foregroundStyle(activity.kind.tint)
        }
    }
}
