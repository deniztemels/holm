import Foundation
import Testing
@testable import IslandCore

struct MeetingLinkTests {
    @Test(arguments: [
        ("Join: https://us02web.zoom.us/j/123?pwd=abc.", "https://us02web.zoom.us/j/123?pwd=abc"),
        ("<a href=\"https://meet.google.com/abc-defg-hij\">Meet</a>", "https://meet.google.com/abc-defg-hij"),
        ("(https://teams.microsoft.com/l/meetup-join/19%3a)", "https://teams.microsoft.com/l/meetup-join/19%3a"),
        ("https://example.com/x then https://zoom.us/j/9", "https://zoom.us/j/9")
    ])
    func findsKnownServices(text: String, link: String) {
        #expect(MeetingLink.find(in: [nil, text])?.absoluteString == link)
    }

    @Test(arguments: [
        "http://zoom.us/j/1",
        "https://zoom.us.evil.com/j/1",
        "https://evilzoom.us/j/1",
        "https://zoom.us@evil.com/j/1",
        "https://user:secret@zoom.us/j/1",
        "https://zoom.us:8443/j/1",
        "https://evil.com/?next=https://evil.com/zoom.us/j/1",
        "zoommtg://zoom.us/join?confno=1",
        "https://zoom.us/",
        "https://docs.google.com/meet.google.com/a",
        "file:///etc/passwd"
    ])
    func rejectsEverythingElse(text: String) {
        #expect(MeetingLink.find(in: [text]) == nil)
    }
}

struct CalendarEventTests {
    let now = Date(timeIntervalSinceReferenceDate: 1_000_000)

    private func event(_ id: String, in minutes: Double, isAllDay: Bool = false, isOff: Bool = false) -> CalendarEvent {
        CalendarEvent(id: id, title: id, start: now + minutes * 60, end: now + minutes * 60 + 3600, isAllDay: isAllDay, isOff: isOff)
    }

    @Test func appearsTenMinutesBeforeTheStart() {
        var board = ActivityBoard()
        board.publish(CalendarEvent.activities(for: [event("a", in: 30)]), from: "calendar")
        #expect(board.ranked(at: now).isEmpty)
        #expect(board.nextChange(after: now) == now + 20 * 60)
        #expect(board.ranked(at: now + 20 * 60).count == 1)
        #expect(board.ranked(at: now + 34 * 60).count == 1)
        #expect(board.ranked(at: now + 35 * 60).isEmpty)
    }

    @Test func allDayAndDeclinedEventsDoNotCount() {
        let events = [event("day", in: 5, isAllDay: true), event("declined", in: 5, isOff: true)]
        #expect(CalendarEvent.activities(for: events).isEmpty)
    }

    @Test func theNextEventMayAlreadyRun() {
        let events = [event("later", in: 90), event("day", in: 1, isAllDay: true), event("running", in: -30), event("over", in: -90)]
        #expect(CalendarEvent.next(in: events, now: now)?.id == "running")
        #expect(CalendarEvent.next(in: [], now: now) == nil)
    }

    @Test func theAgendaShowsWhatIsStillAheadOnThatDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Istanbul"))
        let days = CalendarEvent.days(from: now, calendar: calendar)
        #expect(days.count == 7)
        #expect(days[0] <= now && now < days[1])
        let noon = days[0] + 12 * 3600
        func event(_ id: String, _ start: Date, hours: Double, isAllDay: Bool = false, isOff: Bool = false) -> CalendarEvent {
            CalendarEvent(id: id, title: id, start: start, end: start + hours * 3600, isAllDay: isAllDay, isOff: isOff)
        }
        let events = [
            event("late", days[0] + 23 * 3600, hours: 2),
            event("lunch", noon, hours: 1),
            event("over", noon - 7200, hours: 1),
            event("declined", noon, hours: 1, isOff: true),
            event("holiday", days[0], hours: 24, isAllDay: true)
        ]
        func ids(_ day: Date) -> [String] {
            CalendarEvent.agenda(on: day, in: events, now: noon, calendar: calendar).map(\.id)
        }
        #expect(ids(days[0]) == ["holiday", "lunch", "late"])
        #expect(ids(days[1]) == ["late"])
        #expect(ids(days[2]).isEmpty)
    }

    @Test func placeIsOneReadableLine() {
        var item = event("a", in: 5)
        item.location = "FENS G077\nUniversity"
        #expect(item.place == "FENS G077")
        item.location = "https://zoom.us/j/1"
        #expect(item.place.isEmpty)
    }
}
