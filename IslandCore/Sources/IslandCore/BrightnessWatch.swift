/// Tells a hand on the brightness from the light sensor. Both arrive as the same message,
/// but a key moves the level by a step at once, while the sensor creeps.
public struct BrightnessWatch: Sendable {
    /// Most of one of the sixteen steps of a key.
    private static let step = 0.04
    private static let window = 0.35

    private var samples: [(level: Double, time: Double)] = []

    public init() {}

    /// Returns true if the level has just moved as far as a hand moves it.
    public mutating func receive(_ level: Double, at time: Double) -> Bool {
        // The last one from before the window stays, because the level rested there until now.
        while samples.count > 1, time - samples[1].time > Self.window { samples.removeFirst() }
        defer { samples.append((level, time)) }
        return samples.contains { abs($0.level - level) >= Self.step }
    }
}
