import Foundation
import Testing
@testable import IslandCore

struct SleepTimerTests {
    private let now = Date(timeIntervalSinceReferenceDate: 1000)

    private func progress(_ position: Double, of duration: Double = 200, isPlaying: Bool = true) -> TrackProgress {
        TrackProgress(position: position, duration: duration, isPlaying: isPlaying, at: now)
    }

    @Test func getsQuieterWithoutAJump() {
        let levels = (0...SleepFade.steps).map { SleepFade.level(at: Double($0) / Double(SleepFade.steps)) }
        #expect(levels.first == 1)
        #expect(levels.last == 0)
        #expect(zip(levels, levels.dropFirst()).allSatisfy { $0 >= $1 && $0 - $1 < 0.03 })
        #expect(SleepFade.level(at: 7) == 0)
    }

    @Test func waitsForTheEnd() {
        let end = SongEnd(song: "a")
        #expect(end.step("a", progress(50), at: now) == .wait(until: now + 150 - SongEnd.lead))
        // Somebody moved it back.
        #expect(end.step("a", progress(10), at: now) == .wait(until: now + 190 - SongEnd.lead))
        #expect(end.step("a", progress(199.5), at: now) == .pause)
    }

    @Test func restsWithTheSong() {
        let end = SongEnd(song: "a")
        #expect(end.step("a", progress(50, isPlaying: false), at: now) == .idle)
        #expect(end.step("a", nil, at: now) == .idle)
    }

    @Test func anotherSongMeansItIsOver() {
        let end = SongEnd(song: "a")
        #expect(end.step("b", progress(0), at: now) == .pause)
        #expect(end.step("b", nil, at: now) == .pause)
    }
}
