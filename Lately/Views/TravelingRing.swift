import IslandCore
import SwiftUI

/// The ring of the running timer. One view for all sizes, so it grows out of the closed island into the page.
struct TravelingRing: View {
    var timer: CountdownTimer
    var color: Color
    /// Closed, small steps without an animation are enough and cost next to nothing.
    var isSmall: Bool

    var body: some View {
        TimelineView(CountdownSchedule(deadline: timer.end ?? .distantPast, step: isSmall ? 5 : 1)) { context in
            let remaining = timer.remaining(at: context.date)
            GeometryReader { geometry in
                let side = geometry.size.width
                if remaining > 0 {
                    ProgressRing(
                        value: remaining / max(timer.duration, 1), color: color, lineWidth: max(2.5, side * 0.07), isAnimated: !isSmall
                    )
                }
            }
        }
        .accessibilityHidden(true)
    }
}
