import IslandCore
import SwiftUI

/// One quiet line below the plan: what it is, and how many days are left.
struct CountdownRow: View {
    var countdown: EventCountdown
    var now: Date
    /// Set beside reminders, so all titles begin on one line.
    var markWidth: CGFloat?

    var body: some View {
        HStack(spacing: 11) {
            Capsule()
                .fill(countdown.color.map { Color($0) } ?? .islandCalendar)
                .frame(width: 5, height: 14)
                .frame(width: markWidth)
            HStack(spacing: 6) {
                Text(countdown.title)
                    .foregroundStyle(Color.islandSecondary)
                Text(countdown.remaining(from: now, calendar: .current))
                    .monospacedDigit()
                    // A long title must not push the number away.
                    .layoutPriority(1)
            }
            .font(.islandDetail)
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .frame(height: 18)
        .accessibilityElement(children: .combine)
    }
}
