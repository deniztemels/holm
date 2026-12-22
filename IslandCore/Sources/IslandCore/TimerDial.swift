/// A ring that sets minutes by turning. One turn is an hour, and it goes on turning past it.
public struct TimerDial: Equatable, Sendable {
    public private(set) var minutes: Int
    private var turns: Double
    private var last: Double?

    public init(minutes: Int) {
        let range = CountdownTimer.allowedMinutes
        self.minutes = min(max(minutes, range.lowerBound), range.upperBound)
        turns = Double(self.minutes) / 60
    }

    /// Positions are parts of a turn, clockwise from the top. The first one only takes hold, so nothing jumps.
    /// Returns whether the minutes changed.
    @discardableResult
    public mutating func turn(to position: Double) -> Bool {
        defer { last = position }
        guard let last else { return false }
        var step = position - last
        // The short way around, also across the top.
        if step > 0.5 { step -= 1 }
        if step < -0.5 { step += 1 }
        let range = CountdownTimer.allowedMinutes
        turns = min(max(turns + step, Double(range.lowerBound) / 60), Double(range.upperBound) / 60)
        let old = minutes
        minutes = Int((turns * 60).rounded())
        return minutes != old
    }

    public mutating func release() {
        last = nil
        turns = Double(minutes) / 60
    }
}
