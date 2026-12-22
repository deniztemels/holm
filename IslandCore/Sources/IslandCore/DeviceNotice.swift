import Foundation

/// Notices a charger that was just connected. What was true at launch is no news.
public struct PowerWatch: Sendable {
    private var wasPluggedIn: Bool?

    public init() {}

    public mutating func notice(for battery: BatteryState?) -> Activity? {
        defer { wasPluggedIn = battery?.isPluggedIn }
        guard let battery, battery.isPluggedIn, wasPluggedIn == false else { return nil }
        return Activity(
            id: "power", kind: .powerConnected, title: "Plugged in", detail: "",
            badge: "\(Int((battery.level * 100).rounded()))%"
        )
    }
}

/// Notices headphones and other outputs that took over the sound.
public struct OutputWatch: Sendable {
    private var last: UInt32?
    private var chosen: UInt32?

    public init() {}

    /// The user picked this output in the island and knows about it.
    public mutating func choose(_ output: UInt32) { chosen = output }

    /// Volume and the list of devices report through the same channel, so only a new device counts.
    public mutating func notice(for output: UInt32?, name: String, symbol: String, isBuiltIn: Bool) -> Activity? {
        guard output != last else { return nil }
        let isFirst = last == nil
        last = output
        defer { chosen = nil }
        guard let output, !isFirst, !isBuiltIn, output != chosen else { return nil }
        return Activity(id: "output-\(output)", kind: .outputConnected, title: name, detail: "Sound plays here", symbol: symbol)
    }
}
