import Foundation
import Testing
@testable import IslandCore

struct ConnectionTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1000)

    @Test func aLongGapIsToldOnceAndSoIsItsEnd() {
        var watch = ConnectionWatch()
        #expect(watch.update(isOnline: true, at: start) == nil)
        #expect(watch.update(isOnline: false, at: start + 10) == nil)
        #expect(watch.deadline == start + 13)
        #expect(watch.check(at: start + 12) == nil)
        #expect(watch.check(at: start + 13)?.kind == .connectionLost)
        #expect(watch.deadline == nil)
        #expect(watch.check(at: start + 20) == nil)
        #expect(watch.update(isOnline: false, at: start + 21) == nil)
        #expect(watch.update(isOnline: true, at: start + 30)?.kind == .connectionBack)
        #expect(watch.update(isOnline: true, at: start + 31) == nil)
    }

    @Test func aShortGapIsNoNews() {
        var watch = ConnectionWatch()
        _ = watch.update(isOnline: true, at: start)
        _ = watch.update(isOnline: false, at: start + 1)
        #expect(watch.update(isOnline: true, at: start + 2) == nil)
        #expect(watch.check(at: start + 10) == nil)
    }

    @Test func beingOfflineAtLaunchIsNoNews() {
        var watch = ConnectionWatch()
        #expect(watch.update(isOnline: false, at: start) == nil)
        #expect(watch.deadline == nil)
        #expect(watch.update(isOnline: true, at: start + 60) == nil)
    }

    @Test func wakingUpGetsMoreTime() {
        var watch = ConnectionWatch()
        _ = watch.update(isOnline: true, at: start)
        watch.wake(at: start + 100)
        _ = watch.update(isOnline: false, at: start + 101)
        #expect(watch.check(at: start + 105) == nil)
        #expect(watch.check(at: start + 112)?.kind == .connectionLost)
    }
}
