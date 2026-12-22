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
}
