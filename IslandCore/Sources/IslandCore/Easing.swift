extension Comparable {
    public func clamped(to range: ClosedRange<Self>) -> Self { min(max(self, range.lowerBound), range.upperBound) }
}

/// Goes from zero to one and starts and ends softly. Everything outside stays at the ends.
public func smoothstep(_ value: Double) -> Double {
    let progress = value.clamped(to: 0...1)
    return progress * progress * (3 - 2 * progress)
}
