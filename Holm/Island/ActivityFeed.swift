import AppKit
import IslandCore

/// Collects what the sources publish, puts it in order, and looks again whenever time alone changes that order.
@Observable
final class ActivityFeed {
    /// Everything worth showing right now, most important first.
    private(set) var activities: [Activity] = []
    /// Kinds the user does not want to see. Counts from the next refresh on.
    @ObservationIgnored var hidden: Set<Activity.Kind> = []
    /// Called after every look, with an activity that may open the island by itself.
    @ObservationIgnored var onRefresh: ((_ news: Activity?, _ now: Date) -> Void)?

    @ObservationIgnored private var board = ActivityBoard()
    @ObservationIgnored private var limiter = AnnouncementLimiter()
    private let nextRefresh = Schedule()

    func publish(_ list: [Activity], from source: String) {
        board.publish(list, from: source)
        refresh()
    }

    func refresh() {
        let now = Date.now
        let ranked = board.ranked(at: now, hiding: hidden)
        if ranked != activities { activities = ranked }
        onRefresh?(limiter.next(in: ranked, at: now), now)
        guard let next = board.nextChange(after: now) else { return nextRefresh.cancel() }
        nextRefresh.once(after: max(next.timeIntervalSinceNow, 0) + 0.05) { [weak self] in self?.refresh() }
    }

    /// Waking up and setting the clock both move the wall time under a sleeping task.
    func followClock() {
        NSWorkspace.shared.notificationCenter.listen(for: NSWorkspace.didWakeNotification) { [weak self] in self?.refresh() }
        NotificationCenter.default.listen(for: .NSSystemClockDidChange) { [weak self] in self?.refresh() }
    }
}
