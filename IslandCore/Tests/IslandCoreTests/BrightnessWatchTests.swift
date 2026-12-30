import Testing
@testable import IslandCore

struct BrightnessWatchTests {
    @Test func aStepOfAKeyCounts() {
        var watch = BrightnessWatch()
        let answers = [(0.5, 0.0), (0.5625, 60), (0.5, 120)].map { watch.receive($0.0, at: $0.1) }
        #expect(answers == [.nothing, .soon, .soon])
    }

    @Test func aHandOnASliderCounts() {
        var watch = BrightnessWatch()
        let answers = (0...10).map { watch.receive(0.5 + Double($0) * 0.01, at: Double($0) * 0.03) }
        #expect(answers.last == .soon)
    }

    @Test func theLightSensorDoesNot() {
        var watch = BrightnessWatch()
        // From half to full brightness within ten seconds.
        let answers = (0...200).map { watch.receive(0.5 + Double($0) * 0.0025, at: Double($0) * 0.05) }
        #expect(answers.allSatisfy { $0 == .nothing })
    }

    @Test func theFirstLevelIsNoChange() {
        var watch = BrightnessWatch()
        let answers = [0, 0.1].map { watch.receive(1, at: $0) }
        #expect(answers == [.nothing, .nothing])
    }

    @Test func theChargerBeforeTheLevelDoesNot() {
        var watch = BrightnessWatch()
        _ = watch.receive(0.8, at: 0)
        watch.powerDidChange(at: 60)
        let answers = (1...10).map { watch.receive(0.8 - Double($0) * 0.02, at: 60 + Double($0) * 0.05) }
        #expect(answers.allSatisfy { $0 == .nothing })
    }

    @Test func theChargerAfterTheLevelDoesNot() {
        var watch = BrightnessWatch()
        _ = watch.receive(0.8, at: 0)
        #expect(watch.receive(0.7, at: 60) == .soon)
        watch.powerDidChange(at: 60.1)
        #expect(watch.receive(0.6, at: 60.2) == .nothing)
    }

    @Test func aKeyCountsAgainAfterTheCharger() {
        var watch = BrightnessWatch()
        _ = watch.receive(0.8, at: 0)
        watch.powerDidChange(at: 60)
        _ = watch.receive(0.6, at: 60.5)
        #expect(watch.receive(0.6625, at: 64) == .soon)
    }

    @Test func aKeyThatIsHeldCountsAtOnce() {
        var watch = BrightnessWatch()
        let answers = (0...5).map { watch.receive(0.2 + Double($0) * 0.0625, at: Double($0) * 0.1) }
        #expect(answers == [.nothing, .soon, .soon, .soon, .now, .now])
    }
}
