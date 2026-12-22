import IslandCore
import SwiftUI

/// The second line of an activity. Counts down by itself when there is a deadline.
struct ActivityDetailText: View {
    var activity: Activity

    var body: some View {
        if let deadline = activity.deadline {
            TimelineView(CountdownSchedule(deadline: deadline, step: activity.kind.isCountdown ? 1 : 60)) { context in
                let text = text(until: deadline, now: context.date)
                Text(text)
                    .monospacedDigit()
                    .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText(countsDown: true))
                    .animation(IslandMotion.reduceMotion ? nil : .snappy(duration: 0.3), value: text)
            }
        } else {
            Text(activity.detail)
        }
    }

    private func text(until deadline: Date, now: Date) -> String {
        let time = activity.kind.isCountdown
            ? "\(RemainingTime.clock(deadline.timeIntervalSince(now))) left"
            : RemainingTime.sentence(until: deadline, from: now)
        return activity.detail.isEmpty ? time : "\(time) · \(activity.detail)"
    }
}
