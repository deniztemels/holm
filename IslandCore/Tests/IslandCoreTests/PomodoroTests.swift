import Foundation
import Testing
@testable import IslandCore

struct PomodoroTests {
    let now = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test func theFourthBreakIsTheLongOne() {
        var pomodoro = Pomodoro(plan: .classic)
        var phases: [Pomodoro.Phase] = []
        var rounds: [Int] = []
        for _ in 1...8 {
            phases.append(pomodoro.phase)
            rounds.append(pomodoro.round)
            pomodoro.advance()
        }
        #expect(phases == [.focus, .shortBreak, .focus, .shortBreak, .focus, .shortBreak, .focus, .longBreak])
        #expect(rounds == [1, 1, 2, 2, 3, 3, 4, 4])
        #expect(pomodoro == Pomodoro(plan: .classic))
    }

    @Test func everyPhaseHasItsLength() {
        var pomodoro = Pomodoro(plan: .long)
        #expect(pomodoro.minutes == 50)
        pomodoro.advance()
        #expect(pomodoro.minutes == 10)
        #expect(Pomodoro.Plan.long.minutes(for: .longBreak) == 30)
    }

    @Test func aFinishedFocusOffersTheBreakAndTheOtherWayRound() {
        var pomodoro = Pomodoro(plan: .classic)
        var board = ActivityBoard()
        board.publish(CountdownTimer(minutes: 25, startingAt: now).activities(in: pomodoro), from: "timer")
        #expect(board.ranked(at: now).first?.kind == .timerRunning)
        #expect(board.ranked(at: now).first?.detail == "Round 1 of 4")
        #expect(board.ranked(at: now + 1500).first?.action == .startBreak)
        pomodoro.advance()
        board.publish(CountdownTimer(minutes: 5, startingAt: now).activities(in: pomodoro), from: "timer")
        #expect(board.ranked(at: now).first?.kind == .breakRunning)
        #expect(board.ranked(at: now + 300).first?.kind == .timerFinished)
        #expect(board.ranked(at: now + 300).first?.action == .startFocus)
    }

    @Test func survivesARelaunch() throws {
        var pomodoro = Pomodoro(plan: .long)
        pomodoro.advance()
        #expect(try JSONDecoder().decode(Pomodoro.self, from: JSONEncoder().encode(pomodoro)) == pomodoro)
    }
}
