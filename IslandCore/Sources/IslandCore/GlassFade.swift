/// How the black of the bezel melts into clear glass. All values are fractions of the visible height.
///
/// A low island is black with a thin light along its lower edge. The glass clears up with the height,
/// so growing and shrinking never switch from one material to the other.
public struct GlassFade: Equatable, Sendable {
    /// Up to here the island is solid.
    public var start: Double
    /// What is left of the black at the lower edge.
    public var floor: Double

    private static let low = 34.0
    private static let tall = 210.0

    public init(height: Double) {
        let progress = min(max((height - Self.low) / (Self.tall - Self.low), 0), 1)
        let clarity = progress * progress * (3 - 2 * progress)
        start = 0.66 + (0.3 - 0.66) * clarity
        floor = 0.62 * (1 - clarity)
    }

    /// Opacity of the black at a height between zero at the top and one at the lower edge.
    public func black(at position: Double) -> Double {
        let progress = min(max((position - start) / (1 - start), 0), 1)
        // Without a corner at either end the eye finds no line where the glass begins.
        let eased = progress * progress * progress * (progress * (progress * 6 - 15) + 10)
        return 1 - (1 - floor) * eased
    }
}
