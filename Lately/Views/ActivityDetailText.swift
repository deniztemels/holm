import IslandCore
import SwiftUI

/// The second line of an activity. Counts down by itself when there is a deadline.
struct ActivityDetailText: View {
    var activity: Activity

    var body: some View {
        if let deadline = activity.deadline {
            TimelineView(CountdownSchedule(deadline: deadline, step: activity.kind == .timerRunning ? 1 : 60)) { context in
                Text(text(until: deadline, now: context.date))
                    .monospacedDigit()
            }
        } else {
            Text(activity.detail)
        }
    }

    private func text(until deadline: Date, now: Date) -> String {
        let time = activity.kind == .timerRunning
            ? "\(RemainingTime.clock(deadline.timeIntervalSince(now))) left"
            : RemainingTime.sentence(until: deadline, from: now)
        return activity.detail.isEmpty ? time : "\(time) · \(activity.detail)"
    }
}
