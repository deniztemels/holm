/// Tells a hand on the brightness from the light sensor and from the charger. All arrive as the same message,
/// but a key moves the level by a step at once, while the sensor creeps. macOS also dims the display on battery
/// and brightens it on the charger, as fast as a hand does, so what happens around that moment does not count.
public struct BrightnessWatch: Sendable {
    public enum Answer: Sendable {
        case nothing
        /// Looks like a hand, but the charger may be about to explain it. Counts after `hold`.
        case soon
        case now
    }

    /// Nobody knows whether the level or the news of the charger comes first.
    public static let hold = 0.3
    /// As long as macOS may take to bring the display to its new level.
    private static let settling = 3.0
    /// Moves closer together than this are one.
    private static let pause = 1.0
    /// Most of one of the sixteen steps of a key.
    private static let step = 0.04
    private static let window = 0.35

    private var samples: [(level: Double, time: Double)] = []
    private var lastSwitch: Double?
    private var move: (start: Double, last: Double)?

    public init() {}

    /// The charger was connected or taken away.
    public mutating func powerDidChange(at time: Double) {
        lastSwitch = time
        move = nil
    }

    /// Says whether the level has just moved as far as a hand moves it.
    public mutating func receive(_ level: Double, at time: Double) -> Answer {
        // The last one from before the window stays, because the level rested there until now.
        while samples.count > 1, time - samples[1].time > Self.window { samples.removeFirst() }
        defer { samples.append((level, time)) }
        guard samples.contains(where: { abs($0.level - level) >= Self.step }) else { return .nothing }
        if let lastSwitch, time - lastSwitch < Self.settling { return .nothing }
        let start = move.flatMap { time - $0.last <= Self.pause ? $0.start : nil } ?? time
        move = (start, time)
        return time - start >= Self.hold ? .now : .soon
    }
}
