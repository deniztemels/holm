import Foundation
import Testing
@testable import IslandCore

struct SoundBandsTests {
    private static let rate = 48_000.0

    private func tone(_ frequency: Double, seconds: Double, loudness: Double = 0.3) -> [Float] {
        (0..<Int(seconds * Self.rate)).map { Float(loudness * sin(2 * .pi * frequency * Double($0) / Self.rate)) }
    }

    private func hear(_ samples: [Float], in bands: inout SoundBands) -> [Double] {
        samples.withUnsafeBufferPointer { bands.hear($0) } ?? []
    }

    /// Noise first, so every bar knows how loud it can be.
    private func trained() -> SoundBands {
        var bands = SoundBands(rate: Self.rate)
        for frequency in SoundBands.centers { _ = hear(tone(frequency, seconds: 0.2), in: &bands) }
        return bands
    }

    @Test(arguments: SoundBands.centers.indices) func everyPartHasItsBar(_ index: Int) {
        var bands = trained()
        let heights = hear(tone(SoundBands.centers[index], seconds: 0.5), in: &bands)
        #expect(heights.indices.max { heights[$0] < heights[$1] } == index)
        #expect(heights[index] > 0.9)
        #expect(!bands.isSilent)
    }

    @Test func silenceRestsAndSaysSo() {
        var bands = trained()
        let heights = hear([Float](repeating: 0, count: Int(Self.rate)), in: &bands)
        #expect(bands.isSilent)
        #expect(heights.allSatisfy { abs($0 - SoundBands.lowest) < 0.01 })
    }

    @Test func aQuietSongDancesAsWell() {
        var bands = SoundBands(rate: Self.rate)
        #expect(hear(tone(220, seconds: 1, loudness: 0.01), in: &bands)[1] > 0.8)
    }

    @Test func movesAsOftenAsTheScreenIsDrawn() {
        var bands = SoundBands(rate: Self.rate), steps = 0
        for _ in 0..<100 where !hear(tone(440, seconds: 0.01), in: &bands).isEmpty { steps += 1 }
        #expect(steps == 30)
    }

    @Test func brokenSamplesDoNoHarm() {
        var bands = SoundBands(rate: Self.rate)
        let heights = hear([Float](repeating: .nan, count: 4800) + tone(700, seconds: 0.3), in: &bands)
        #expect(heights.allSatisfy { $0.isFinite && (0...1).contains($0) })
    }

    @Test func readsOneOfTwoChannels() {
        var one = SoundBands(rate: Self.rate), two = SoundBands(rate: Self.rate)
        let mono = tone(700, seconds: 0.2), stereo: [Float] = mono.flatMap { [$0, 0] as [Float] }
        let first = hear(mono, in: &one)
        #expect(stereo.withUnsafeBufferPointer { two.hear($0, every: 2) } == first)
    }
}
