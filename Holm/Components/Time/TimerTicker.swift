import IslandCore
import SwiftUI

/// Redraws its content once a second while the timer runs, and never while it is paused.
struct TimerTicker<Content: View>: View {
    var timer: CountdownTimer
    @ViewBuilder var content: (TimeInterval) -> Content

    var body: some View {
        TimelineView(CountdownSchedule(deadline: timer.end ?? .distantPast, step: 1)) { context in
            content(timer.remaining(at: context.date))
        }
    }
}

extension CountdownTimer {
    var end: Date? {
        if case .running(let end) = state { end } else { nil }
    }
}
