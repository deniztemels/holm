import Foundation

/// Collects activities from every source and puts them in order.
public struct ActivityBoard: Sendable {
    private var activities: [String: [Activity]] = [:]

    public init() {}

    public mutating func publish(_ list: [Activity], from source: String) {
        activities[source] = list
    }

    /// Most important first. Within a kind the closest deadline wins, then the oldest, then the identifier,
    /// so the order never depends on which source published first.
    public func ranked(at now: Date, hiding hidden: Set<Activity.Kind> = []) -> [Activity] {
        activities.values.joined()
            .filter { $0.isVisible(at: now) && !hidden.contains($0.kind) }
            .sorted(by: Self.precedes)
    }

    /// What the closed island has room for, out of everything there is: one thing, and beside it a second one.
    /// That the Mac stays awake is not worth a second place, and a song is worth more than what only goes on quietly.
    public static func resting(_ ranked: [Activity]) -> [Activity] {
        let staying = ranked.filter { !$0.kind.isOnlyAnnounced }
        guard let first = staying.first, let second = staying.dropFirst().first, second.kind != .awake else { return Array(staying.prefix(1)) }
        if second.kind.givesWayToMusic, let song = staying.dropFirst().first(where: { $0.kind == .music }) { return [first, song] }
        return [first, second]
    }

    /// The next moment the order can change without a source publishing again.
    public func nextChange(after now: Date) -> Date? {
        activities.values.joined()
            .flatMap { [$0.start, $0.end] }
            .compactMap(\.self)
            .filter { $0 > now }
            .min()
    }

    private static func precedes(_ first: Activity, _ second: Activity) -> Bool {
        if first.kind != second.kind { return first.kind.priority < second.kind.priority }
        let firstDeadline = first.deadline ?? .distantFuture
        let secondDeadline = second.deadline ?? .distantFuture
        if firstDeadline != secondDeadline { return firstDeadline < secondDeadline }
        let firstStart = first.start ?? .distantFuture
        let secondStart = second.start ?? .distantFuture
        if firstStart != secondStart { return firstStart < secondStart }
        return first.id < second.id
    }
}
