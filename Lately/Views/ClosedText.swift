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
                    // Rolling every second costs 9% of a processor core, so here only the minutes roll.
                    .animation(
                        IslandMotion.reduceMotion ? nil : .snappy(duration: 0.3),
                        value: RemainingTime.minutes(until: deadline, from: context.date)
                    )
            }
            .font(.islandBody)
            .foregroundStyle(activity.kind.tint)
        } else if let badge = activity.badge {
            Text(badge)
                .monospacedDigit()
                .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText())
                .animation(IslandMotion.reduceMotion ? nil : .snappy(duration: 0.3), value: badge)
                .font(.islandBody)
                .foregroundStyle(activity.kind.tint)
        }
    }
}
