import Testing
@testable import IslandCore

struct BrightnessWatchTests {
    @Test func aStepOfAKeyCounts() {
        var watch = BrightnessWatch()
        let answers = [(0.5, 0.0), (0.5625, 60), (0.5, 120)].map { watch.receive($0.0, at: $0.1) }
        #expect(answers == [false, true, true])
    }

    @Test func aHandOnASliderCounts() {
        var watch = BrightnessWatch()
        let answers = (0...10).map { watch.receive(0.5 + Double($0) * 0.01, at: Double($0) * 0.03) }
        #expect(answers.last == true)
    }

    @Test func theLightSensorDoesNot() {
        var watch = BrightnessWatch()
        // From half to full brightness within ten seconds.
        let answers = (0...200).map { watch.receive(0.5 + Double($0) * 0.0025, at: Double($0) * 0.05) }
        #expect(!answers.contains(true))
    }

    @Test func theFirstLevelIsNoChange() {
        var watch = BrightnessWatch()
        let answers = [0, 0.1].map { watch.receive(1, at: $0) }
        #expect(answers == [false, false])
    }
}
