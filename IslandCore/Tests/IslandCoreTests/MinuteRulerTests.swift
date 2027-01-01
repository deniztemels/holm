import Testing
@testable import IslandCore

struct MinuteRulerTests {
    private let ruler = MinuteRuler(spacing: 10, range: 1...180)

    @Test func goesWithTheFinger() {
        #expect(ruler.position(from: 15, movedBy: -50) == 20)
        #expect(ruler.position(from: 15, movedBy: 50) == 10)
        #expect(ruler.position(from: 15, movedBy: 0) == 15)
    }

    @Test func givesWayBehindItsEnds() {
        let before = ruler.position(from: 2, movedBy: 100), after = ruler.position(from: 179, movedBy: -10_000)
        #expect(before < 1 && before > -2)
        #expect(after > 180 && after < 183)
        #expect(ruler.rest(near: before) == 1)
        #expect(ruler.rest(near: after) == 180)
    }

    @Test func restsOnALine() {
        #expect(ruler.rest(near: 15.4) == 15)
        #expect(ruler.rest(near: 15.6) == 16)
        #expect(ruler.rest(near: .nan) == 1)
        #expect(ruler.minute(at: 52, from: 15) == 20)
        #expect(ruler.minute(at: -400, from: 15) == 1)
    }

    @Test func showsOnlyWhatFits() {
        #expect(ruler.visible(at: 15, length: 300) == 0...31)
        #expect(ruler.visible(at: 180, length: 300) == 164...180)
        #expect(ruler.visible(at: -2, length: 20).lowerBound == 0)
    }

    @Test func stepsLeadToMultiples() {
        #expect([44, 45, 1].map { MinuteRuler.step(from: $0, by: 5) } == [45, 50, 5])
        #expect([44, 45, 5].map { MinuteRuler.step(from: $0, by: -5) } == [40, 40, 0])
    }

    @Test func linesLightUpAtTheMark() {
        #expect(MinuteRuler.light(of: 14, at: 15) == 1)
        #expect(MinuteRuler.light(of: 16, at: 15) == 0)
        #expect(MinuteRuler.light(of: 16, at: 15.25) == 0.25)
        #expect(MinuteRuler.light(of: 15, at: 15) == 1)
    }
}
