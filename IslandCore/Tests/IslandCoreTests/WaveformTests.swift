import Testing
@testable import IslandCore

struct WaveformTests {
    @Test func startsEveryBarAtItsPattern() {
        #expect(Waveform.rounds.map { $0[0] } == Waveform.start)
    }

    @Test func goesThroughThePointsOfThePattern() {
        for (round, pattern) in zip(Waveform.rounds, Waveform.patterns) {
            for (index, height) in pattern.enumerated() {
                let step = Int((Double(index) / Double(pattern.count) * Double(round.count)).rounded())
                #expect(abs(round[step] - height) < 0.07)
            }
        }
    }

    @Test func neverJumpsNotEvenBackToTheBeginning() {
        for round in Waveform.rounds {
            for (height, next) in zip(round, round.dropFirst() + round.prefix(1)) { #expect(abs(next - height) < 0.12) }
        }
    }

    @Test func staysInsideAndTakesDifferentTimes() {
        #expect(Waveform.rounds.joined().allSatisfy { 0.2...1 ~= $0 })
        #expect(Set(Waveform.rounds.map(\.count)).count == Waveform.rounds.count)
    }
}
