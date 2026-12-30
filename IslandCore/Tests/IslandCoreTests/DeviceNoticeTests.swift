import Foundation
import Testing
@testable import IslandCore

struct DeviceNoticeTests {
    private func battery(_ isPluggedIn: Bool) -> BatteryState { BatteryState(level: 0.68, isPluggedIn: isPluggedIn) }

    @Test func onlyConnectingTheChargerIsNews() {
        var watch = PowerWatch()
        #expect(watch.notice(for: battery(true)) == nil)
        #expect(watch.notice(for: battery(false)) == nil)
        #expect(watch.notice(for: battery(true))?.badge == "68%")
        #expect(watch.notice(for: battery(true)) == nil)
        #expect(watch.notice(for: nil) == nil)
        #expect(watch.notice(for: battery(true)) == nil)
    }

    @Test func aLowBatteryIsSaidOnce() {
        func level(_ level: Double, _ isPluggedIn: Bool = false) -> BatteryState { BatteryState(level: level, isPluggedIn: isPluggedIn) }
        var watch = PowerWatch()
        #expect(watch.notice(for: level(0.21)) == nil)
        let notice = watch.notice(for: level(0.2))
        #expect(notice?.kind == .batteryLow && notice?.title == "Low Battery" && notice?.badge == "20%")
        #expect(watch.notice(for: level(0.2)) == nil)
        #expect(watch.notice(for: level(0.19)) == nil)
        // Charged for a while, and on the way down again.
        #expect(watch.notice(for: level(0.19, true))?.kind == .powerConnected)
        #expect(watch.notice(for: level(0.25, true)) == nil)
        #expect(watch.notice(for: level(0.25)) == nil)
        #expect(watch.notice(for: level(0.18))?.badge == "18%")
        // Low at launch is no news.
        var late = PowerWatch()
        #expect(late.notice(for: level(0.15)) == nil)
        #expect(late.notice(for: level(0.14)) == nil)
    }

    @Test func aLowBatterySaysHowLongItLasts() {
        var watch = PowerWatch()
        _ = watch.notice(for: BatteryState(level: 0.21, isPluggedIn: false, minutesLeft: 44))
        #expect(watch.notice(for: BatteryState(level: 0.2, isPluggedIn: false, minutesLeft: 40))?.detail == "40m left")
    }

    @Test func aChargeThatBeginsLaterIsAdded() {
        var watch = PowerWatch()
        _ = watch.notice(for: battery(false))
        #expect(watch.notice(for: battery(true))?.detail == "")
        #expect(watch.update == nil)
        let charging = BatteryState(level: 0.68, isPluggedIn: true, isCharging: true)
        #expect(watch.notice(for: charging) == nil)
        #expect(watch.update?.id == "power" && watch.update?.detail == "Charging")
        #expect(watch.notice(for: charging) == nil)
        #expect(watch.update == nil)
    }

    @Test func aFullBatteryIsSaidOnce() {
        var watch = PowerWatch()
        #expect(watch.notice(for: BatteryState(level: 0.99, isPluggedIn: true)) == nil)
        #expect(watch.notice(for: BatteryState(level: 1, isPluggedIn: true))?.title == "Fully charged")
        #expect(watch.notice(for: BatteryState(level: 1, isPluggedIn: true)) == nil)
    }

    @Test func onlyANewOutputOutsideTheMacIsNews() {
        var watch = OutputWatch()
        #expect(watch.notice(for: 1, name: "Speakers", symbol: "", isBuiltIn: true) == nil)
        #expect(watch.notice(for: 2, name: "AirPods", symbol: "headphones", isBuiltIn: false)?.title == "AirPods")
        #expect(watch.notice(for: 2, name: "AirPods", symbol: "headphones", isBuiltIn: false) == nil)
        #expect(watch.notice(for: 1, name: "Speakers", symbol: "", isBuiltIn: true) == nil)
        watch.choose(3)
        #expect(watch.notice(for: 3, name: "Display", symbol: "display", isBuiltIn: false) == nil)
        #expect(watch.notice(for: 2, name: "AirPods", symbol: "headphones", isBuiltIn: false) != nil)
    }

    @Test func headphonesAtLaunchAreNoNews() {
        var watch = OutputWatch()
        #expect(watch.notice(for: 2, name: "AirPods", symbol: "headphones", isBuiltIn: false) == nil)
    }

    @Test func onlyAnEndThatJustHappenedIsCelebrated() {
        let now = Date(timeIntervalSinceReferenceDate: 1000)
        let over = Activity(id: "t", kind: .timerFinished, title: "", start: now)
        #expect(over.hasJustBegun(at: now + 2))
        #expect(!over.hasJustBegun(at: now + 60))
        #expect(!Activity(id: "t", kind: .timerFinished, title: "").hasJustBegun(at: now))
    }

    @Test func aNoticeIsShorterThanAnAnnouncement() {
        var machine = HoverMachine()
        machine.announce(at: 0, for: HoverMachine.noticeDuration)
        #expect(machine.nextDeadline == HoverMachine.noticeDuration)
        machine.announce(at: 1)
        #expect(machine.nextDeadline == 1 + HoverMachine.announcementDuration)
    }

    @Test func onlyAnAnswerTakesThePlaceOfTheQuickLook() {
        var machine = HoverMachine()
        machine.movePointer(to: .over, at: 0)
        machine.tick(at: 1)
        #expect(machine.phase == .peek)
        machine.announce(at: 2)
        #expect(machine.phase == .peek)
        machine.announce(at: 2, for: HoverMachine.noticeDuration, isAnswer: true)
        #expect(machine.phase == .announcement)
        // It waits for the pointer like every other one.
        machine.tick(at: 60)
        #expect(machine.phase == .announcement)
        machine.movePointer(to: .outside, at: 61)
        machine.tick(at: 64)
        #expect(machine.phase == .closed)
    }
}
