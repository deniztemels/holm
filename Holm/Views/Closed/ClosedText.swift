import IslandCore
import SwiftUI

struct ClosedText: View {
    var activity: Activity
    /// Beside a camera housing there is no room for seconds or words.
    var isNarrow = false

    var body: some View {
        if let deadline = activity.deadline {
            let isTicking = activity.kind.isCountdown && !activity.isStay && !isNarrow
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
            .font(.islandClock)
            .foregroundStyle(activity.tint)
        } else if let since = activity.since {
            // A moment behind each step, so it has surely been reached.
            TimelineView(.periodic(from: since + 0.02, by: isNarrow ? 60 : 1)) { context in
                Text(isNarrow ? "\(Int(context.date.timeIntervalSince(since) / 60))m" : RemainingTime.passed(context.date.timeIntervalSince(since)))
                    .monospacedDigit()
            }
            .font(.islandClock)
            .foregroundStyle(activity.tint)
        } else if let badge = activity.badge, !isNarrow || ClosedMetrics.isNumber(badge) {
            Text(badge)
                .monospacedDigit()
                .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText())
                .animation(IslandMotion.reduceMotion ? nil : .snappy(duration: 0.3), value: badge)
                .font(activity.kind.isBattery ? .islandCharge : ClosedMetrics.isNumber(badge) ? .islandClock : .islandBody)
                // Words are plain, because the symbol beside them already has the color.
                .foregroundStyle(ClosedMetrics.isNumber(badge) ? activity.tint : .white)
                .opacity(activity.isPaused ? 0.6 : 1)
        }
    }
}
