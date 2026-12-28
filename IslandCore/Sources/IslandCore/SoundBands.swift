import Foundation

/// Turns sound into the heights of the five bars beside a song, from the bass on the left to the cymbals on the right.
///
/// Five narrow filters are far cheaper than a whole spectrum, and nobody can see the difference on bars this small.
public struct SoundBands: Sendable {
    /// In hertz.
    static let centers = [70.0, 220, 700, 2200, 6500]
    /// A bar never disappears completely.
    static let lowest = 0.16
    /// Below this there is nothing to hear.
    private static let silence = 1e-5

    /// Each lets one part of the sound through. All of them take a sample at once, and the places after the fifth stay empty.
    private struct Filters {
        private var b0 = SIMD8<Double>(), a1 = SIMD8<Double>(), a2 = SIMD8<Double>()
        private var x1 = 0.0, x2 = 0.0, y1 = SIMD8<Double>(), y2 = SIMD8<Double>()

        init(centers: [Double], rate: Double) {
            for (band, center) in centers.enumerated() {
                // Wide enough that the five of them leave no gaps.
                let angle = 2 * Double.pi * min(center, rate * 0.45) / rate, alpha = sin(angle) / (2 * 0.8), a0 = 1 + alpha
                b0[band] = alpha / a0
                a1[band] = -2 * cos(angle) / a0
                a2[band] = (1 - alpha) / a0
            }
        }

        mutating func pass(_ x: Double) -> SIMD8<Double> {
            let y = b0 * (x - x2) - a1 * y1 - a2 * y2
            (x2, x1, y2, y1) = (x1, x, y1, y)
            return y
        }
    }

    private var filters: Filters
    private var energy = SIMD8<Double>()
    private var count = 0
    public let samplesPerStep: Int
    /// The loudest moment of every part a while ago. Quiet songs dance as high as loud ones.
    private var peaks = Array(repeating: 0.004, count: 5)
    private var shown = Array(repeating: SoundBands.lowest, count: 5)
    /// Nothing could be heard in the last step.
    public private(set) var isSilent = true

    /// The rate says how many samples a second has, the steps how often the bars move.
    public init(rate: Double, steps: Double = Waveform.rate) {
        filters = Filters(centers: Self.centers, rate: rate)
        samplesPerStep = max(Int(rate / steps), 1)
    }

    /// Returns new heights whenever a step is full. Of samples that do not follow each other only every so many are read.
    public mutating func hear(_ samples: UnsafeBufferPointer<Float>, every stride: Int = 1) -> [Double]? {
        var heights: [Double]?
        var index = 0
        while index < samples.count {
            let sample = Double(samples[index])
            index += max(stride, 1)
            let parts = filters.pass(sample.isFinite ? sample : 0)
            energy += parts * parts
            count += 1
            if count >= samplesPerStep { heights = finishStep() }
        }
        return heights
    }

    private mutating func finishStep() -> [Double] {
        var loudest = 0.0
        for band in shown.indices {
            let level = (energy[band] / Double(count)).squareRoot()
            loudest = max(loudest, level)
            // Forgets a loud part within about ten seconds.
            peaks[band] = max(level, peaks[band] * 0.996, 0.0008)
            let height = max(pow(level / peaks[band], 0.8), Self.lowest)
            // Up at once with the beat, and down a little slower, so it can be seen.
            shown[band] += (height - shown[band]) * (height > shown[band] ? 0.75 : 0.3)
        }
        energy = SIMD8()
        count = 0
        isSilent = loudest < Self.silence
        return shown
    }
}
