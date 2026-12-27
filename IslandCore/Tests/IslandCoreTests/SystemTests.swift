import Foundation
import Testing
@testable import IslandCore

struct SystemTests {
    let now = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test func onlyASustainedLoadIsAProblem() {
        var watch = LoadWatch(threshold: 0.9, duration: 120)
        let readings: [(value: Double, second: Double)] = [
            (0.99, 0), (0.99, 90), (0.99, 120), (0.5, 122), (0.99, 124), (0.99, 200)
        ]
        let results = readings.map { watch.isStrained(by: $0.value, at: now + $0.second) }
        #expect(results == [false, false, true, false, false, false])
    }

    @Test func batteryTellsItsTimeOnlyWhenKnown() {
        func time(_ minutes: Int?) -> String? { BatteryState(level: 0.5, isPluggedIn: false, minutesLeft: minutes).timeLeft }
        #expect(time(200) == "3h 20m")
        #expect(time(120) == "2h")
        #expect(time(45) == "45m")
        // macOS says -1 while it still counts, and 0 once the battery is full.
        #expect(time(-1) == nil)
        #expect(time(0) == nil)
        #expect(time(nil) == nil)
    }

    @Test func batteryWarnsAtTenPercentWithoutPower() {
        #expect(BatteryState(level: 0.11, isPluggedIn: false).activities.isEmpty)
        #expect(BatteryState(level: 0.1, isPluggedIn: true).activities.isEmpty)
        #expect(BatteryState(level: 0.1, isPluggedIn: false).activities.first?.detail == "10% left")
    }

    @Test func diskWarnsAboveItsLimit() {
        #expect(SystemReading(processor: 0, memory: 0.99, disk: 0.95).activities(processorIsStrained: false).isEmpty)
        #expect(SystemReading(processor: 0, memory: 0, disk: 0.96).activities(processorIsStrained: false).map(\.id) == ["disk"])
        #expect(SystemReading(processor: 1, memory: 0, disk: 0.1).activities(processorIsStrained: true).map(\.id) == ["processor"])
    }

    @Test func aWarningLeavesAndDoesNotComeBackByItself() {
        var watch = StrainWatch()
        func isSeen(disk: Double = 0, processor: Bool = false, _ second: Double) -> Bool {
            watch.activities(for: SystemReading(processor: 0, memory: 0, disk: disk), processorIsStrained: processor, at: now + second)
                .contains { $0.isVisible(at: now + second) }
        }
        #expect(isSeen(disk: 0.96, 0))
        #expect(isSeen(disk: 0.96, 3))
        #expect(!isSeen(disk: 0.96, 5))
        #expect(!isSeen(disk: 0.97, 90_000))
        // A little space more and less is no news.
        #expect(!isSeen(disk: 0.94, 90_100))
        #expect(!isSeen(disk: 0.96, 90_200))
        #expect(!isSeen(disk: 0.8, 90_300))
        #expect(isSeen(disk: 0.96, 90_400))

        #expect(isSeen(processor: true, 100_000))
        #expect(!isSeen(processor: true, 100_030))
        #expect(!isSeen(100_060))
        #expect(!isSeen(processor: true, 100_300))
        #expect(!isSeen(101_000))
        #expect(isSeen(processor: true, 101_300))
    }

    @Test func loadIsTheShareOfBusyTicks() {
        let first = ProcessorTicks(busy: 100, total: 1000)
        #expect(ProcessorTicks(busy: 150, total: 1100).load(since: first) == 0.5)
        #expect(ProcessorTicks(busy: 10, total: 20).load(since: first) == 0)
        #expect(first.load(since: first) == 0)
    }
}
