import Foundation

/// The dancing bars beside a song, as heights from zero to one.
///
/// They move in steps on purpose. macOS puts the whole screen together again for every frame of a smooth animation, sixty
/// times a second and whatever frame rate the animation asks for. Between two steps nothing changes, so nothing is drawn.
public enum Waveform {
    /// In a second. Goes evenly into the sixty frames of a display.
    public static let rate = 30.0

    /// The way of every bar, from which it comes back to the beginning.
    static let patterns: [[Double]] = [
        [0.35, 0.9, 0.5, 0.75],
        [0.8, 0.4, 1, 0.55],
        [0.5, 1, 0.3, 0.85],
        [0.95, 0.5, 0.75, 0.35],
        [0.4, 0.7, 0.45, 0.9]
    ]

    /// Where every bar begins.
    public static let start = patterns.map { $0[0] }

    /// One round of every bar. Each takes a little longer than the one before, so they never dance in step.
    public static let rounds: [[Double]] = patterns.enumerated().map { index, pattern in
        let count = Int(((1.1 + Double(index) * 0.13) * rate).rounded())
        return (0..<count).map { height(of: pattern, at: Double($0) / Double(count)) }
    }

    /// A soft curve through all points of the pattern and back to the first one.
    private static func height(of pattern: [Double], at part: Double) -> Double {
        let place = part * Double(pattern.count)
        let index = Int(place)
        let t = place - Double(index)
        func point(_ offset: Int) -> Double { pattern[(index + offset + pattern.count) % pattern.count] }
        let (before, from, to, after) = (point(-1), point(0), point(1), point(2))
        let slope = (to - before) / 2
        let nextSlope = (after - from) / 2
        let height = (2 * t * t * t - 3 * t * t + 1) * from + (t * t * t - 2 * t * t + t) * slope
            + (3 * t * t - 2 * t * t * t) * to + (t * t * t - t * t) * nextSlope
        return min(max(height, 0), 1)
    }
}
