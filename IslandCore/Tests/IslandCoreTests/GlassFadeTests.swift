import Testing
@testable import IslandCore

struct GlassFadeTests {
    @Test func aClosedIslandStaysBlack() {
        for height in [0.0, 18, 30] {
            let fade = GlassFade(height: height)
            #expect(fade.black(at: 0.66) == 1)
            #expect(fade.black(at: 1) > 0.6)
        }
    }

    @Test func anOpenIslandHasAClearLowerHalf() {
        let fade = GlassFade(height: 168)
        #expect(fade.closedness == 0)
        #expect(fade.black(at: 0.34) == 1)
        #expect(fade.black(at: 0.6) < 0.001)
    }

    @Test func nothingJumpsWhileItGrows() {
        for height in stride(from: 18.0, to: 300, by: 1) {
            let (small, large) = (GlassFade(height: height), GlassFade(height: height + 1))
            for step in 0...50 {
                let position = Double(step) / 50
                #expect(abs(small.black(at: position) - large.black(at: position)) < 0.03)
            }
        }
    }
}
