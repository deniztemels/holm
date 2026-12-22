/// Two fingers on the closed island: sideways skips a track, up and down change the volume.
/// The first few points decide the direction, and it holds until the fingers lift.
public struct ClosedGesture: Sendable {
    public enum Event: Equatable, Sendable {
        case skip(SwipeTracker.Turn)
        /// Points moved since the last event, positive when the content moves down.
        case level(Double)
    }

    private enum Axis { case horizontal, vertical }

    private static let decision = 8.0
    private static let skipDistance = 36.0
    private var axis: Axis?
    private var horizontal = 0.0
    private var vertical = 0.0
    private var isDone = false

    /// How far the island is pulled sideways. Lets go as soon as the track changes.
    public var pull: Double { axis == .horizontal && !isDone ? horizontal : 0 }

    public init() {}

    public mutating func begin() { self = ClosedGesture() }

    public mutating func move(x: Double, y: Double) -> Event? {
        horizontal += x
        vertical += y
        if axis == nil, max(abs(horizontal), abs(vertical)) >= Self.decision {
            axis = abs(horizontal) > abs(vertical) ? .horizontal : .vertical
        }
        switch axis {
        case .vertical:
            return y == 0 ? nil : .level(y)
        case .horizontal:
            guard !isDone, abs(horizontal) >= Self.skipDistance else { return nil }
            isDone = true
            return .skip(horizontal < 0 ? .next : .previous)
        case nil:
            return nil
        }
    }
}

/// Places on a level that can be felt.
public enum LevelNotch {
    /// True when the level passes a tenth or arrives at an end.
    public static func isCrossed(from old: Double, to new: Double) -> Bool {
        guard old != new else { return false }
        if new <= 0 || new >= 1 { return true }
        // A tiny tolerance, because three tenths are not exactly 0.3.
        return Int((old * 10 + 1e-9).rounded(.down)) != Int((new * 10 + 1e-9).rounded(.down))
    }
}
