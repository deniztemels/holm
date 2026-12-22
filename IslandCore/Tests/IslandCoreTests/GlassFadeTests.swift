import Testing
@testable import IslandCore

struct GlassFadeTests {
    @Test func aClosedIslandStaysDark() {
        let fade = GlassFade(height: 30)
        #expect(fade.black(at: 0.6) == 1)
        #expect(fade.black(at: 1) > 0.6)
    }

    @Test func anOpenIslandEndsInClearGlass() {
        let fade = GlassFade(height: 260)
        #expect(fade.black(at: 0) == 1)
        #expect(fade.black(at: 0.8) < 0.2)
        #expect(fade.black(at: 1) == 0)
    }

    @Test func nothingJumps() {
        for height in stride(from: 18.0, to: 400, by: 1) {
            let (small, large) = (GlassFade(height: height), GlassFade(height: height + 1))
            for step in 0..<50 {
                let position = Double(step) / 50
                #expect(abs(small.black(at: position) - large.black(at: position)) < 0.03)
                #expect(small.black(at: position) >= small.black(at: position + 0.02))
            }
        }
    }
}
