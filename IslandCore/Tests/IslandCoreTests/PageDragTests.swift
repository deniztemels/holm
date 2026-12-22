import Testing
@testable import IslandCore

struct PageDragTests {
    /// Even steps, 60 times a second.
    private func drag(_ steps: [Double], y: Double = 0) -> (drag: PageDrag, end: Double) {
        var drag = PageDrag()
        for (index, step) in steps.enumerated() { drag.move(x: step, y: y, at: Double(index) / 60) }
        return (drag, Double(steps.count - 1) / 60)
    }

    @Test func theFirstPointsDecideTheAxis() {
        #expect(drag([2, 2]).drag.axis == nil)
        #expect(drag([4, 4]).drag.axis == .horizontal)
        #expect(drag([4, 4], y: 5).drag.axis == .vertical)
    }

    @Test func aSlowShortDragGoesBackAndALongOneTurns() {
        let short = drag(Array(repeating: -2, count: 25))
        #expect(short.drag.turn(at: short.end + 0.2) == nil)
        let long = drag(Array(repeating: -4, count: 40))
        #expect(long.drag.turn(at: long.end + 0.2) == .next)
    }

    @Test func aFlickTurnsEvenIfItWasShort() {
        let flick = drag([8, 14, 16, 14])
        #expect(flick.drag.turn(at: flick.end + 0.01) == .previous)
        #expect(flick.drag.velocity(at: flick.end + 0.5) == 0)
    }

    @Test func thrownBackItStays() {
        let back = drag(Array(repeating: -8, count: 16) + [10, 20, 24])
        #expect(back.drag.turn(at: back.end) == nil)
    }

    @Test func theEndGivesWayLessAndLess() {
        #expect(PageDrag.resisted(0, limit: 60) == 0)
        #expect(PageDrag.resisted(30, limit: 60) < 15)
        #expect(PageDrag.resisted(-5000, limit: 60) > -60)
    }
}
