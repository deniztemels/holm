import IslandCore
import SwiftUI

struct ClosedText: View {
    var activity: Activity

    var body: some View {
        if let deadline = activity.deadline {
            TimelineView(CountdownSchedule(deadline: deadline, step: 60)) { context in
                Text(RemainingTime.compact(until: deadline, from: context.date))
                    .monospacedDigit()
            }
            .font(.islandBody)
        } else if let badge = activity.badge {
            Text(badge)
                .monospacedDigit()
                .font(.islandBody)
        }
    }
}
