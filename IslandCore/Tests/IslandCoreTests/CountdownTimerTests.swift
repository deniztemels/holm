import Foundation
import Testing
@testable import IslandCore

struct CountdownTimerTests {
    let now = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test func survivesSleepAndRelaunch() throws {
        let timer = CountdownTimer(minutes: 25, startingAt: now)
        let stored = try JSONDecoder().decode(CountdownTimer.self, from: JSONEncoder().encode(timer))
        #expect(stored == timer)
        #expect(stored.remaining(at: now + 600) == 900)
        #expect(stored.isFinished(at: now + 8 * 3600))
    }

    @Test func pausingStopsTheCountdown() {
        var timer = CountdownTimer(minutes: 5, startingAt: now)
        timer.pause(at: now + 60)
        #expect(timer.remaining(at: now + 9999) == 240)
        timer.resume(at: now + 1000)
        #expect(timer.remaining(at: now + 1000) == 240)
        #expect(timer.isFinished(at: now + 1240))
    }

    @Test func extendingWorksInEveryState() {
        var timer = CountdownTimer(minutes: 5, startingAt: now)
        timer.extend(byMinutes: 5, at: now + 60)
        #expect(timer.remaining(at: now + 60) == 540)
        timer.pause(at: now + 60)
        timer.extend(byMinutes: 5, at: now + 90)
        #expect(timer.remaining(at: now + 90) == 840)
        timer.resume(at: now + 90)
        timer.extend(byMinutes: 5, at: now + 5000)
        #expect(timer.remaining(at: now + 5000) == 300)
        #expect(timer.duration == 300)
    }

    @Test func aFinishedTimerCannotBePaused() {
        var timer = CountdownTimer(minutes: 1, startingAt: now)
        timer.pause(at: now + 61)
        #expect(!timer.isPaused)
    }

    @Test func durationIsLimited() {
        #expect(CountdownTimer(minutes: 0, startingAt: now).duration == 60)
        #expect(CountdownTimer(minutes: 9999, startingAt: now).duration == 180 * 60)
    }

    @Test func theBoardSwitchesToTheFinishedTimer() {
        var board = ActivityBoard()
        let timer = CountdownTimer(minutes: 5, startingAt: now)
        board.publish(timer.activities(), from: "timer")
        #expect(board.ranked(at: now + 1).map(\.kind) == [.timerRunning])
        #expect(board.nextChange(after: now + 1) == now + 300)
        #expect(board.ranked(at: now + 300).map(\.kind) == [.timerFinished])
    }

    @Test func aPausedTimerStandsStillWhereItWas() {
        var timer = CountdownTimer(minutes: 25, startingAt: now)
        timer.pause(at: now + 41)
        #expect(timer.activities()[0].badge == "24:19")
        #expect(abs((timer.activities()[0].progress ?? 0) - 1459.0 / 1500) < 0.001)
    }

    @Test func theClosedIslandAlwaysHasSomethingToSay() {
        var pomodoro = Pomodoro(plan: .classic)
        let timer = CountdownTimer(minutes: 25, startingAt: now)
        #expect(timer.activities()[1].badge == "Done")
        #expect(timer.activities(in: pomodoro)[1].badge == "Break")
        pomodoro.advance()
        #expect(timer.activities(in: pomodoro)[1].badge == "Focus")
        for state in [AgentRecord.State.running, .waiting, .finished] {
            #expect(AgentRecord(session: "a", state: state, folder: "b", updated: now).activity.badge != nil)
        }
        #expect(SystemReading(processor: 1, memory: 0, disk: 1).activities(processorIsStrained: true).allSatisfy { $0.badge != nil })
    }
}
