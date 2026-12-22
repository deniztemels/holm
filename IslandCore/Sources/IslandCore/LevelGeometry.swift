/// Maps a level between 0 and 1 to the width of a capsule fill and back.
/// The fill never gets narrower than its own height, so its end always stays round.
public struct LevelGeometry: Equatable, Sendable {
    public var length: Double
    public var thickness: Double

    public init(length: Double, thickness: Double) {
        self.length = length
        self.thickness = thickness
    }

    private var travel: Double { max(length - thickness, 0) }

    public func fillLength(for value: Double) -> Double {
        thickness + travel * Self.clamp(value)
    }

    /// The end of the fill follows the pointer, so a drag and the drawn width agree.
    public func value(at position: Double) -> Double {
        guard travel > 0 else { return 0 }
        return Self.clamp((position - thickness) / travel)
    }

    public static func clamp(_ value: Double) -> Double {
        value.isFinite ? value.clamped(to: 0...1) : 0
    }
}
