import SwiftUI

/// Draws once at the start and then again at each of these moments.
struct MomentSchedule: TimelineSchedule {
    var moments: [Date]

    func entries(from start: Date, mode: TimelineScheduleMode) -> [Date] {
        // SwiftUI never draws the last entry, so one follows that nobody waits for.
        [start] + moments.filter { $0 > start } + [.distantFuture]
    }
}
