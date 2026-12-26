import Foundation

/// Short countdown texts, always rounded up so that "1 min" never hides a passed deadline.
enum RemainingTime {
    static func minutes(until deadline: Date, from now: Date) -> Int {
        max(Int((deadline.timeIntervalSince(now) / 60).rounded(.up)), 0)
    }

    /// Seconds only fit beside the closed island during the last hour.
    static func ticking(_ seconds: TimeInterval) -> String {
        // A full hour would need a third number.
        seconds > 3599 ? "\(Int((seconds / 60).rounded(.up)))m" : clock(seconds)
    }

    /// Of a stopwatch, always rounded down.
    static func passed(_ seconds: TimeInterval) -> String {
        let seconds = max(Int(seconds), 0)
        return seconds < 3600 ? "\(seconds / 60):\(seconds % 60 < 10 ? "0" : "")\(seconds % 60)" : "\(seconds / 60)m"
    }

    static func compact(until deadline: Date, from now: Date) -> String {
        "\(minutes(until: deadline, from: now))m"
    }

    static func sentence(until deadline: Date, from now: Date) -> String {
        let minutes = minutes(until: deadline, from: now)
        return minutes > 0 ? "in \(minutes) min" : "now"
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let total = max(Int(seconds.rounded(.up)), 0)
        let pattern: Duration.TimeFormatStyle.Pattern = total >= 3600 ? .hourMinuteSecond : .minuteSecond
        return Duration.seconds(total).formatted(.time(pattern: pattern))
    }
}
