/// Two fingers that move a page. The first few points decide whether they mean the page or what lies on it.
public struct PageDrag: Equatable, Sendable {
    public enum Axis: Sendable { case horizontal, vertical }

    private static let decision = 6.0
    /// A quarter of a page, or a quick flick that would have come this far.
    private static let turnDistance = 100.0
    /// How much of its speed a page keeps when the fingers let go, in seconds.
    private static let carry = 0.16
    /// Fingers that rested before they lifted throw nothing.
    private static let rest = 0.08

    public private(set) var axis: Axis?
    /// Since the axis was decided, positive to the right.
    public private(set) var translation = 0.0
    private var speed = 0.0
    private var lastTime: Double?
    private var horizontal = 0.0
    private var vertical = 0.0

    public init() {}

    public mutating func move(x: Double, y: Double, at time: Double) {
        let elapsed = lastTime.map { time - $0 } ?? 0
        lastTime = time
        if axis == nil {
            horizontal += x
            vertical += y
            guard max(abs(horizontal), abs(vertical)) >= Self.decision else { return }
            axis = abs(horizontal) > abs(vertical) * 1.2 ? .horizontal : .vertical
        }
        translation += x
        // Single events are uneven, so the last few share the vote.
        if elapsed > 0 { speed = elapsed > Self.rest ? x / elapsed : speed * 0.4 + x / elapsed * 0.6 }
    }

    /// In points per second at the moment the fingers lift.
    public func velocity(at time: Double) -> Double {
        guard let lastTime, time - lastTime < Self.rest else { return 0 }
        return speed.clamped(to: -4000...4000)
    }

    public func turn(at time: Double) -> SwipeTracker.Turn? {
        let reach = translation + velocity(at: time) * Self.carry
        // Thrown back at the last moment, it stays.
        guard abs(reach) >= Self.turnDistance, reach * translation > 0 else { return nil }
        return reach < 0 ? .next : .previous
    }

    /// Beyond the last page it still gives way, but less and less.
    public static func resisted(_ distance: Double, limit: Double) -> Double {
        let length = abs(distance)
        return (distance < 0 ? -1 : 1) * limit * length / (length + limit * 2)
    }
}
