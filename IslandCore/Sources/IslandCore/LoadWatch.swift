import Foundation

/// Tells a real problem from a short peak.
public struct LoadWatch: Equatable, Sendable {
    public var threshold: Double
    public var duration: TimeInterval
    private var highSince: Date?

    public init(threshold: Double, duration: TimeInterval) {
        self.threshold = threshold
        self.duration = duration
    }

    /// Returns true once every reading has stayed above the threshold for the whole duration.
    public mutating func isStrained(by value: Double, at now: Date) -> Bool {
        guard value > threshold else {
            highSince = nil
            return false
        }
        let since = highSince ?? now
        highSince = since
        return now.timeIntervalSince(since) >= duration
    }
}

/// Lets a warning about the processor or the disk speak up once and leave again. A disk can stay full for weeks.
public struct StrainWatch: Sendable {
    /// As long as the island says it, so nothing of it is left in the closed one.
    public static let duration = HoverMachine.announcementDuration
    /// Space comes and goes by itself. Only this much more of it makes the next warning news.
    static let diskMargin = 0.02

    private var began: [String: Date] = [:]

    public init() {}

    public mutating func activities(for reading: SystemReading, processorIsStrained: Bool, at now: Date) -> [Activity] {
        if reading.disk < SystemReading.diskLimit - Self.diskMargin { began["disk"] = nil }
        if !processorIsStrained, let start = began["processor"], now.timeIntervalSince(start) >= AnnouncementLimiter.quietPeriod { began["processor"] = nil }
        return reading.activities(processorIsStrained: processorIsStrained).map { activity in
            var activity = activity
            let start = began[activity.id] ?? now
            began[activity.id] = start
            activity.start = start
            activity.end = start + Self.duration
            return activity
        }
    }
}
