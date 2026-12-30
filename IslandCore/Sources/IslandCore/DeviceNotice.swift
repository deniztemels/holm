import Foundation

/// Notices a charger that was just connected, a battery that got low and one that is full. What was true at launch is no news.
public struct PowerWatch: Sendable {
    private var last: BatteryState?
    private var secondLast: BatteryState?

    public init() {}

    public mutating func notice(for battery: BatteryState?) -> Activity? {
        defer { (secondLast, last) = (last, battery) }
        guard let battery, let last else { return nil }
        let percent = Int((battery.level * 100).rounded())
        if battery.isPluggedIn, !last.isPluggedIn {
            return connected(battery)
        }
        if battery.isPluggedIn, battery.level >= 1, last.level < 1 {
            return Activity(id: "power-full", kind: .powerConnected, title: "Fully charged", badge: "100%", progress: 1)
        }
        // Only on the way down, and once, because the next percent is below the line already.
        if !battery.isPluggedIn, battery.level <= BatteryState.lowLevel, last.level > BatteryState.lowLevel {
            return Activity(id: "power-low", kind: .batteryLow, title: "Low Battery", detail: battery.timeLeft.map { "\($0) left" } ?? "", badge: "\(percent)%", progress: battery.level)
        }
        return nil
    }

    /// The charge often begins a moment after the charger was connected. Then the last notice has more to say.
    public var update: Activity? {
        guard let last, let secondLast, secondLast.isPluggedIn, last.isPluggedIn, last.isCharging, !secondLast.isCharging else { return nil }
        return connected(last)
    }

    private func connected(_ battery: BatteryState) -> Activity {
        Activity(
            id: "power", kind: .powerConnected, title: "Plugged in", detail: battery.isCharging ? "Charging" : "",
            badge: "\(Int((battery.level * 100).rounded()))%", progress: battery.level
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
        return Activity(id: "output-\(output)", kind: .outputConnected, title: name, symbol: symbol)
    }
}
