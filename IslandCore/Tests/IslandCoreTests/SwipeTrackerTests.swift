import Testing
@testable import IslandCore

struct SwipeTrackerTests {
    @Test func turnsOnePagePerSwipe() {
        var swipe = SwipeTracker()
        #expect(swipe.move(x: -20, y: 2) == nil)
        #expect(swipe.move(x: -20, y: 2) == .next)
        #expect(swipe.move(x: -200, y: 0) == nil)
        swipe.begin()
        #expect(swipe.move(x: 50, y: 0) == .previous)
    }

    @Test func leavesVerticalScrollingAlone() {
        var swipe = SwipeTracker()
        #expect(swipe.move(x: -40, y: 60) == nil)
        #expect(swipe.move(x: -5, y: 100) == nil)
    }
}
