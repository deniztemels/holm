/// How the black of the bezel melts into clear glass. Positions are fractions of the visible height.
///
/// Closed, the island is black with a thin light along its lower edge. Open, its lower half is clear.
/// The one turns into the other with the height, so growing never switches the material.
public struct GlassFade: Equatable, Sendable {
    /// One while the island is closed, zero as soon as it is tall enough for a page.
    public let closedness: Double
    private let openStart: Double

    private static let closed = 34.0
    private static let open = 120.0

    public init(height: Double) {
        let progress = min(max((height - Self.closed) / (Self.open - Self.closed), 0), 1)
        closedness = 1 - progress * progress * (3 - 2 * progress)
        // A low island has its only line of text in the middle, so the black reaches a little further there.
        openStart = 0.34 + 0.16 * min(max((140 - height) / 60, 0), 1)
    }

    /// Opacity of the black at a position between zero at the top and one at the lower edge.
    public func black(at position: Double) -> Double {
        let clear = Self.eased((position - openStart) / 0.26)
        let light = 0.38 * Self.eased((position - 0.66) / 0.34)
        return 1 - (clear * (1 - closedness) + light * closedness)
    }

    /// Hides where the fade begins and ends.
    private static func eased(_ value: Double) -> Double {
        let progress = min(max(value, 0), 1)
        return progress * progress * (3 - 2 * progress)
    }
}
