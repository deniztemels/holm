import Foundation

/// Tells a lost connection from a short gap, such as the change from one network to another.
public struct ConnectionWatch: Equatable, Sendable {
    /// A gap has to last this long to be news.
    public static let patience: TimeInterval = 3
    /// After sleep, Wi-Fi needs a moment to come back.
    public static let waking: TimeInterval = 12

    private var isOnline: Bool?
    private var lostAt: Date?
    private var quietUntil = Date.distantPast
    /// The loss was told, so its end is news as well.
    private var isTold = false

    public init() {}

    /// When to call `check` the next time.
    public var deadline: Date? {
        guard !isTold, let lostAt else { return nil }
        return max(lostAt + Self.patience, quietUntil)
    }

    public mutating func wake(at now: Date) { quietUntil = now + Self.waking }

    /// What was true at launch is no news.
    public mutating func update(isOnline: Bool, at now: Date) -> Activity? {
        defer { self.isOnline = isOnline }
        guard let wasOnline = self.isOnline, wasOnline != isOnline else { return nil }
        guard isOnline else {
            lostAt = now
            return nil
        }
        lostAt = nil
        guard isTold else { return nil }
        isTold = false
        return Activity(id: "connection", kind: .connectionBack, title: "Back online")
    }

    public mutating func check(at now: Date) -> Activity? {
        guard let deadline, now >= deadline else { return nil }
        isTold = true
        return Activity(id: "connection", kind: .connectionLost, title: "No internet")
    }
}
