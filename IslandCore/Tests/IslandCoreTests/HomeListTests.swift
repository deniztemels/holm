import Testing
@testable import IslandCore

struct HomeListTests {
    @Test func keepsTheOrderAndDropsWhatItDoesNotKnow() {
        let list = HomeList(names: ["system", "weather", "music", "system"])
        #expect(list.shown == [.system, .music])
        #expect(HomeList(names: list.names) == list)
        #expect(list.hidden == [.timer, .event, .sound, .shelf])
    }

    @Test func aNewModuleGoesToTheEnd() {
        var list = HomeList.standard
        list.toggle(.system)
        #expect(list.shown == [.music, .timer, .system])
        list.toggle(.music)
        #expect(list.shown == [.timer, .system])
    }

    @Test func movingStaysInsideTheList() {
        var list = HomeList([.music, .timer, .system])
        list.move(.system, to: 0)
        #expect(list.shown == [.system, .music, .timer])
        list.move(.system, to: 9)
        #expect(list.shown == [.music, .timer, .system])
        list.move(.timer, to: -3)
        #expect(list.shown == [.timer, .music, .system])
        list.move(.shelf, to: 0)
        #expect(list.shown == [.timer, .music, .system])
    }

    @Test func everythingCanBeRemoved() {
        #expect(HomeList(names: []).shown.isEmpty)
    }

    @Test func aRunningClockIsThereWithoutBeingChosen() {
        let list = HomeList([.event, .music, .system])
        #expect(list.modules(hasPlayer: true, hasClock: true) == [.event, .music, .timer, .system])
        #expect(list.modules(hasPlayer: false, hasClock: true) == [.timer, .event, .system])
        #expect(list.modules(hasPlayer: true, hasClock: false) == list.shown)
        // Somebody chose a place for it.
        #expect(HomeList([.timer, .music]).modules(hasPlayer: true, hasClock: true) == [.timer, .music])
        // The player was called although it is not on the page.
        #expect(HomeList([.system]).modules(hasPlayer: true, hasClock: true) == [.music, .timer, .system])
    }
}
