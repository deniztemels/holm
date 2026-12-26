import Foundation

/// Decides which activities may open the island by themselves.
public struct AnnouncementLimiter: Sendable {
    public static let quietPeriod: TimeInterval = 10 * 60

    private var known: Set<String> = []
    private var lastAnnouncement: [Activity.Kind: Date] = [:]

    public init() {}

    /// Returns the most important new activity worth announcing. Expects a ranked list.
    public mutating func next(in ranked: [Activity], at now: Date) -> Activity? {
        let fresh = ranked.filter { !known.contains($0.id) }
        known = Set(ranked.map(\.id))
        guard let activity = fresh.first(where: { isAllowed($0, at: now) }) else { return nil }
        lastAnnouncement[activity.kind] = now
        return activity
    }

    private func isAllowed(_ activity: Activity, at now: Date) -> Bool {
        guard activity.kind.isAnnounced else { return false }
        guard !activity.kind.ignoresRepeatLimit, let last = lastAnnouncement[activity.kind] else { return true }
        // Both moments come from timers, which are never exact. An event speaks again ten minutes later, when it begins.
        return now.timeIntervalSince(last) >= Self.quietPeriod - 0.9
    }
}
