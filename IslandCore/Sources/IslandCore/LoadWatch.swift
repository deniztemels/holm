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
