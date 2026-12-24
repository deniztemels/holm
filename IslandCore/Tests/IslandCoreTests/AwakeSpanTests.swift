import Foundation
import Testing
@testable import IslandCore

struct AwakeSpanTests {
    let now = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test func endsByItselfOrNotAtAll() {
        let hour = AwakeSpan.oneHour.activity(from: now)
        #expect(hour.isVisible(at: now + 3599))
        #expect(!hour.isVisible(at: now + 3600))
        #expect(AwakeSpan.untilTurnedOff.activity(from: now).isVisible(at: now + 1_000_000))
    }

    @Test func everythingElseComesFirst() {
        let others = Activity.Kind.allCases.filter { !$0.isNotice && $0 != .awake }
        #expect(others.allSatisfy { $0.priority < Activity.Kind.awake.priority })
    }
}
