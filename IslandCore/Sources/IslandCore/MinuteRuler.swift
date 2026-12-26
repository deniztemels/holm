/// A ruler with a line for every minute that slides below a fixed mark. Turns the way of a finger into minutes.
public struct MinuteRuler: Equatable, Sendable {
    /// Between two lines, in points.
    public var spacing: Double
    public var range: ClosedRange<Int>

    public init(spacing: Double, range: ClosedRange<Int>) {
        self.spacing = spacing
        self.range = range
    }

    private var bounds: ClosedRange<Double> { Double(range.lowerBound)...Double(range.upperBound) }

    /// The ruler goes with the finger, so moving it to the left leads to later minutes. Behind its ends it gives way less and less.
    public func position(from start: Double, movedBy points: Double) -> Double {
        let free = start - points / spacing
        let inside = free.clamped(to: bounds)
        return inside + PageDrag.resisted(free - inside, limit: 3)
    }

    /// Where it comes to rest: always on a line.
    public func rest(near position: Double) -> Int {
        guard position.isFinite else { return range.lowerBound }
        return Int(position.clamped(to: bounds).rounded())
    }

    /// The minute below a point that lies so far beside the mark.
    public func minute(at distance: Double, from position: Double) -> Int { rest(near: position + distance / spacing) }

    /// The minutes that a ruler of this length shows. Zero is the beginning, even if nobody can choose it.
    public func visible(at position: Double, length: Double) -> ClosedRange<Int> {
        let half = length / 2 / spacing + 1
        let first = max(Int((position - half).rounded(.down)), 0)
        return first...max(Int((position + half).rounded(.up)).clamped(to: first...max(range.upperBound, first)), first)
    }

    /// How bright a line is: one for the time that was chosen, zero for the rest, and in between while it passes the mark.
    public static func light(of minute: Int, at position: Double) -> Double { (position - Double(minute) + 0.5).clamped(to: 0...1) }
}
