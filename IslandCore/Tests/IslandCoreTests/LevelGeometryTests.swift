import Testing
@testable import IslandCore

struct LevelGeometryTests {
    let geometry = LevelGeometry(length: 200, thickness: 32)

    @Test func emptyLevelIsStillACircle() {
        #expect(geometry.fillLength(for: 0) == 32)
        #expect(geometry.fillLength(for: 1) == 200)
    }

    @Test(arguments: [0, 0.25, 0.5, 0.9, 1]) func dragAndDrawingAgree(value: Double) {
        let position = geometry.fillLength(for: value)
        #expect(abs(geometry.value(at: position) - value) < 0.0001)
    }

    @Test func positionsOutsideTheTrackAreClamped() {
        #expect(geometry.value(at: -50) == 0)
        #expect(geometry.value(at: 900) == 1)
        #expect(LevelGeometry(length: 10, thickness: 32).value(at: 5) == 0)
    }

    @Test func invalidLevelsAreEmpty() {
        #expect(geometry.fillLength(for: .nan) == 32)
    }
}
