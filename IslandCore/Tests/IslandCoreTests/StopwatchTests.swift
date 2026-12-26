import Foundation
import Testing
@testable import IslandCore

struct StopwatchTests {
    private let now = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test func countsWithoutItsPauses() {
        var watch = Stopwatch(startingAt: now)
        #expect(watch.elapsed(at: now + 12) == 12)
        watch.pause(at: now + 12)
        #expect(watch.isPaused)
        #expect(watch.elapsed(at: now + 500) == 12)
        watch.pause(at: now + 600)
        watch.resume(at: now + 1000)
        #expect(watch.elapsed(at: now + 1005) == 17)
        #expect(watch.since == now + 988)
    }

    @Test func neverCountsBelowZero() {
        #expect(Stopwatch(startingAt: now).elapsed(at: now - 60) == 0)
    }

    @Test func lapsAddUp() {
        var watch = Stopwatch(startingAt: now)
        watch.endLap(at: now + 10)
        watch.endLap(at: now + 25)
        #expect(watch.laps == [10, 15])
        #expect(watch.lap(at: now + 32) == 7)
        watch.pause(at: now + 32)
        watch.endLap(at: now + 40)
        #expect(watch.laps.count == 2)
    }

    @Test func knowsTheBestAndTheWorstLap() {
        var watch = Stopwatch(startingAt: now)
        watch.endLap(at: now + 10)
        watch.endLap(at: now + 18)
        #expect(watch.extremes == nil)
        watch.endLap(at: now + 40)
        #expect(watch.extremes?.fastest == 1)
        #expect(watch.extremes?.slowest == 2)
        var even = Stopwatch(startingAt: now)
        for lap in 1...3 { even.endLap(at: now + Double(lap) * 10) }
        #expect(even.extremes == nil)
    }

    @Test func staysBelowATimer() {
        var watch = Stopwatch(startingAt: now)
        var board = ActivityBoard()
        board.publish([watch.activity], from: "stopwatch")
        #expect(board.ranked(at: now + 5).first?.since == now)
        board.publish(CountdownTimer(minutes: 5, startingAt: now).activities(), from: "timer")
        #expect(ActivityBoard.resting(board.ranked(at: now)).map(\.kind) == [.timerRunning, .stopwatch])
        watch.pause(at: now + 65)
        #expect(watch.activity.badge == "1:05")
        #expect(watch.activity.since == nil && watch.activity.isPaused)
        #expect(Activity.Kind.stopwatch.isClock && !Activity.Kind.stopwatch.isCountdown && !Activity.Kind.stopwatch.isAnnounced)
    }

    @Test func survivesARelaunch() throws {
        var watch = Stopwatch(startingAt: now)
        watch.endLap(at: now + 9)
        #expect(try JSONDecoder().decode(Stopwatch.self, from: JSONEncoder().encode(watch)) == watch)
    }
}
