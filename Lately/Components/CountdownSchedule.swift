import SwiftUI

/// Wakes a view exactly when the remaining time reaches the next whole step, and never more often.
struct CountdownSchedule: TimelineSchedule {
    var deadline: Date
    var step: TimeInterval

    func entries(from startDate: Date, mode: Mode) -> AnyIterator<Date> {
        let deadline = deadline
        let step = step
        var next: Date? = startDate
        return AnyIterator {
            guard let current = next else { return nil }
            let remaining = deadline.timeIntervalSince(current)
            if remaining <= 0 {
                next = nil
            } else {
                let steps = (remaining / step).rounded(.up) - 1
                next = deadline.addingTimeInterval(-steps * step + 0.02)
            }
            return current
        }
    }
}
