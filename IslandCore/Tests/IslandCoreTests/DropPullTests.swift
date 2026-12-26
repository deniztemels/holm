import IslandCore
import Testing

struct DropPullTests {
    @Test func shakyClickPullsNothing() {
        #expect(DropPull.reach(for: 3) == 0)
        #expect(DropPull.reach(for: -40) == 0)
        #expect(DropPull.tension(ofReach: 0) == 0)
    }

    @Test func givesWayLessAndLess() {
        let steps = stride(from: 4.0, through: 74, by: 10).map(DropPull.reach)
        let gains = zip(steps.dropFirst(), steps).map { $0 - $1 }
        #expect(gains.allSatisfy { $0 > 0 })
        #expect(zip(gains.dropFirst(), gains).allSatisfy { $0 < $1 })
    }

    @Test func letsGoAtTheEnd() {
        #expect(!DropPull.letsGo(at: 73))
        #expect(DropPull.letsGo(at: 74))
        #expect(DropPull.tension(ofReach: DropPull.reach(for: 74)) == 1)
        #expect(DropPull.tension(ofReach: 500) == 1)
    }
}
