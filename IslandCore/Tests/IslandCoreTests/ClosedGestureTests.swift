import Testing
@testable import IslandCore

struct ClosedGestureTests {
    @Test func sidewaysSkipsOnceUntilTheFingersLift() {
        var gesture = ClosedGesture()
        let events = (0..<20).compactMap { _ in gesture.move(x: -10, y: 1) }
        #expect(events == [.skip(.next)])
        gesture.begin()
        #expect((0..<6).compactMap { _ in gesture.move(x: 10, y: 0) } == [.skip(.previous)])
    }

    @Test func theDirectionHolds() {
        var gesture = ClosedGesture()
        #expect(gesture.move(x: 1, y: 5) == nil)
        #expect(gesture.move(x: 1, y: 5) == .level(5))
        // Drifting sideways later must not skip a track.
        #expect((0..<9).allSatisfy { _ in gesture.move(x: 20, y: 0) == nil })
        #expect(gesture.move(x: 0, y: -3) == .level(-3))
    }

    @Test func tenthsAndEndsAreFelt() {
        #expect(!LevelNotch.isCrossed(from: 0.31, to: 0.38))
        #expect(LevelNotch.isCrossed(from: 0.38, to: 0.41))
        #expect(LevelNotch.isCrossed(from: 0.05, to: 0))
        #expect(LevelNotch.isCrossed(from: 0.98, to: 1))
        #expect(!LevelNotch.isCrossed(from: 1, to: 1))
    }

    @Test func pullsOnlySidewaysAndOnlyUntilTheTrackChanges() {
        var gesture = ClosedGesture()
        _ = gesture.move(x: 10, y: 0)
        #expect(gesture.pull == 10)
        _ = gesture.move(x: 30, y: 0)
        #expect(gesture.pull == 0)
        gesture.begin()
        _ = gesture.move(x: 0, y: 20)
        #expect(gesture.pull == 0)
    }
}
