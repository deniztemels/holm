/// Turns the many small steps of a trackpad swipe into at most one page turn.
public struct SwipeTracker: Sendable {
    public enum Turn: Sendable { case next, previous }

    private static let distance = 36.0
    private var horizontal = 0.0
    private var vertical = 0.0
    private var isDone = false

    public init() {}

    public mutating func begin() { self = SwipeTracker() }

    /// Deltas are positive when the content moves right and down.
    public mutating func move(x: Double, y: Double) -> Turn? {
        horizontal += x
        vertical += y
        guard !isDone, abs(horizontal) >= Self.distance, abs(horizontal) > abs(vertical) * 1.5 else { return nil }
        isDone = true
        return horizontal < 0 ? .next : .previous
    }
}
