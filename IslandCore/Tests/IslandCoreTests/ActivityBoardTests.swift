import Foundation
import Testing
@testable import IslandCore

struct ActivityBoardTests {
    let now = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test func orderFollowsImportance() {
        var board = ActivityBoard()
        board.publish([Activity(id: "m", kind: .music, title: "")], from: "music")
        board.publish([Activity(id: "t", kind: .timerRunning, title: "")], from: "timer")
        #expect(board.ranked(at: now).map(\.id) == ["t", "m"])
        board.publish([Activity(id: "a", kind: .agentWaiting, title: "")], from: "agents")
        #expect(board.ranked(at: now).first?.id == "a")
        board.publish([], from: "agents")
        #expect(board.ranked(at: now).first?.id == "t")
    }

    @Test func tiesUseDeadlineThenAgeThenIdentifier() {
        var board = ActivityBoard()
        board.publish([
            Activity(id: "late", kind: .eventSoon, title: "", deadline: now + 500),
            Activity(id: "soon", kind: .eventSoon, title: "", deadline: now + 60)
        ], from: "calendar")
        #expect(board.ranked(at: now).map(\.id) == ["soon", "late"])
        board.publish([
            Activity(id: "b", kind: .agentWaiting, title: "", start: now - 10),
            Activity(id: "c", kind: .agentWaiting, title: "", start: now - 90),
            Activity(id: "a", kind: .agentWaiting, title: "", start: now - 10)
        ], from: "agents")
        #expect(board.ranked(at: now).prefix(3).map(\.id) == ["c", "a", "b"])
    }

    @Test func activitiesExpire() {
        var board = ActivityBoard()
        board.publish([Activity(id: "e", kind: .eventSoon, title: "", start: now, end: now + 60)], from: "calendar")
        #expect(board.ranked(at: now - 1).isEmpty)
        #expect(board.nextChange(after: now - 1) == now)
        #expect(board.ranked(at: now).count == 1)
        #expect(board.nextChange(after: now) == now + 60)
        #expect(board.ranked(at: now + 60).isEmpty)
        #expect(board.nextChange(after: now + 60) == nil)
    }

    @Test func hiddenKindsAreSkipped() {
        var board = ActivityBoard()
        board.publish([Activity(id: "m", kind: .music, title: "")], from: "music")
        #expect(board.ranked(at: now, hiding: [.music]).isEmpty)
    }
}

struct AnnouncementLimiterTests {
    let now = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test func sameKindStaysQuietForTenMinutes() {
        var limiter = AnnouncementLimiter()
        #expect(limiter.next(in: [Activity(id: "1", kind: .eventSoon, title: "")], at: now)?.id == "1")
        #expect(limiter.next(in: [Activity(id: "2", kind: .eventSoon, title: "")], at: now + 599) == nil)
        #expect(limiter.next(in: [Activity(id: "3", kind: .eventSoon, title: "")], at: now + 600)?.id == "3")
    }

    @Test func anActivityIsAnnouncedOnce() {
        var limiter = AnnouncementLimiter()
        let list = [Activity(id: "1", kind: .eventSoon, title: "")]
        #expect(limiter.next(in: list, at: now) != nil)
        #expect(limiter.next(in: list, at: now + 3600) == nil)
    }

    @Test(arguments: [Activity.Kind.agentWaiting, .timerFinished]) func urgentKindsRepeat(kind: Activity.Kind) {
        var limiter = AnnouncementLimiter()
        #expect(limiter.next(in: [Activity(id: "1", kind: kind, title: "")], at: now) != nil)
        #expect(limiter.next(in: [Activity(id: "2", kind: kind, title: "")], at: now + 1) != nil)
    }

    @Test func quietKindsAreNeverAnnounced() {
        var limiter = AnnouncementLimiter()
        #expect(limiter.next(in: [Activity(id: "1", kind: .music, title: "")], at: now) == nil)
    }
}

struct NotchGeometryTests {
    @Test func measuresTheGapBetweenTheMenuBarAreas() {
        let notch = NotchGeometry(screenWidth: 1512, topInset: 32, leftArea: 656, rightArea: 656)
        #expect(notch == NotchGeometry(width: 200, height: 32))
    }

    @Test func plainScreensHaveNone() {
        #expect(NotchGeometry(screenWidth: 1680, topInset: 0, leftArea: nil, rightArea: nil) == nil)
        #expect(NotchGeometry("200") == nil)
        #expect(NotchGeometry("200x32") == NotchGeometry(width: 200, height: 32))
    }

    @Test func eventsAreAnnouncedButDoNotStay() {
        let event = Activity(id: "event", kind: .eventSoon, title: "Lecture"), timer = Activity(id: "timer", kind: .timerRunning, title: "Timer")
        let song = Activity(id: "music", kind: .music, title: "Song"), awake = Activity(id: "awake", kind: .awake, title: "Awake")
        #expect(ActivityBoard.resting([event, timer, song]) == [timer, song])
        #expect(ActivityBoard.resting([event]).isEmpty)
        #expect(ActivityBoard.resting([timer, awake]) == [timer])
        #expect(ActivityBoard.resting([event, awake]) == [awake])
        #expect(event.kind.isAnnounced)
    }

    @Test func aSongKeepsItsWavesBesideAClock() {
        func one(_ kind: Activity.Kind) -> Activity { Activity(id: "\(kind)", kind: kind, title: "") }
        let song = one(.music)
        #expect(ActivityBoard.resting([one(.timerRunning), one(.stopwatch), song]).map(\.kind) == [.timerRunning, .music])
        #expect(ActivityBoard.resting([one(.stopwatch), one(.downloading), song]).map(\.kind) == [.stopwatch, .music])
        // Somebody who is being listened to should see that, and a question is not hidden by a song.
        #expect(ActivityBoard.resting([one(.timerRunning), one(.microphone), song]).map(\.kind) == [.timerRunning, .microphone])
        #expect(ActivityBoard.resting([one(.agentWaiting), one(.timerFinished), song]).map(\.kind) == [.agentWaiting, .timerFinished])
        #expect(ActivityBoard.resting([one(.timerRunning), one(.stopwatch)]).count == 2)
    }
}
