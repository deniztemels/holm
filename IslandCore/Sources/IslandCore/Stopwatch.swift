import Foundation

/// Counts up. Stores when it began instead of counting, so sleep and relaunch cannot make it drift.
public struct Stopwatch: Codable, Equatable, Sendable {
    public enum State: Codable, Equatable, Sendable {
        /// The moment it would have begun without any pause.
        case running(since: Date)
        case paused(elapsed: TimeInterval)
    }

    /// Nobody reads more, and the list would only grow.
    public static let mostLaps = 99

    public private(set) var state: State
    /// How long each finished lap took, the first one first.
    public private(set) var laps: [TimeInterval] = []

    public init(startingAt now: Date) { state = .running(since: now) }

    public var isPaused: Bool { since == nil }

    public var since: Date? {
        if case .running(let since) = state { since } else { nil }
    }

    /// Never below zero, even if the clock of the Mac was set back.
    public func elapsed(at now: Date) -> TimeInterval {
        switch state {
        case .running(let since): max(now.timeIntervalSince(since), 0)
        case .paused(let elapsed): elapsed
        }
    }

    /// Since the last lap ended.
    public func lap(at now: Date) -> TimeInterval { max(elapsed(at: now) - laps.reduce(0, +), 0) }

    public mutating func pause(at now: Date) {
        guard !isPaused else { return }
        state = .paused(elapsed: elapsed(at: now))
    }

    public mutating func resume(at now: Date) {
        guard case .paused(let elapsed) = state else { return }
        state = .running(since: now - elapsed)
    }

    public mutating func endLap(at now: Date) {
        guard !isPaused, laps.count < Self.mostLaps else { return }
        laps.append(lap(at: now))
    }

    /// The best and the worst lap. With fewer than three there is nothing to compare.
    public var extremes: (fastest: Int, slowest: Int)? {
        guard laps.count > 2,
              let fastest = laps.indices.min(by: { laps[$0] < laps[$1] }),
              let slowest = laps.indices.max(by: { laps[$0] < laps[$1] }), fastest != slowest else { return nil }
        return (fastest, slowest)
    }

    public var activity: Activity {
        switch state {
        case .running(let since):
            return Activity(id: "stopwatch", kind: .stopwatch, title: "Stopwatch", detail: laps.isEmpty ? "" : "Lap \(laps.count + 1)", since: since)
        case .paused(let elapsed):
            let seconds = Int(elapsed)
            return Activity(
                id: "stopwatch", kind: .stopwatch, title: "Stopwatch", detail: "Paused",
                badge: seconds < 3600 ? "\(seconds / 60):\(seconds % 60 < 10 ? "0" : "")\(seconds % 60)" : "\(seconds / 60)m", isPaused: true
            )
        }
    }
}
