import Testing
@testable import IslandCore

@Suite struct EasingTests {
    @Test func staysInsideOfTheRange() {
        #expect(5.clamped(to: 1...3) == 3)
        #expect((-1.0).clamped(to: 0...1) == 0)
        #expect(0.4.clamped(to: 0...1) == 0.4)
    }

    @Test func startsAndEndsSoftly() {
        #expect(smoothstep(-2) == 0)
        #expect(smoothstep(0.5) == 0.5)
        #expect(smoothstep(3) == 1)
        #expect(smoothstep(0.1) < 0.1)
        #expect(smoothstep(0.9) > 0.9)
    }
}
