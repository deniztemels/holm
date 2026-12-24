import Foundation
import Testing
@testable import IslandCore

struct EventCountdownTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return calendar
    }()

    private func date(_ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: month, day: day, hour: hour, minute: minute))!
    }

    private func event(_ start: Date, _ title: String = "Final") -> CalendarEvent {
        CalendarEvent(id: title, source: "source", title: title, start: start, end: start + 7200)
    }

    @Test func countsNightsAndNotHours() {
        let exam = EventCountdown(event(date(1, 13, 9)))
        #expect(exam.remaining(from: date(1, 1, 23, 59), calendar: calendar) == "12 days")
        #expect(exam.remaining(from: date(1, 11, 23, 59), calendar: calendar) == "2 days")
        #expect(exam.remaining(from: date(1, 12, 0, 1), calendar: calendar) == "tomorrow")
        #expect(exam.remaining(from: date(1, 13, 20), calendar: calendar) == "today")
    }

    /// In the night to March 28 the clock skips an hour, so the days have only 23 hours together.
    @Test func aShorterDayCountsToo() {
        #expect(EventCountdown(event(date(3, 29))).days(from: date(3, 27), calendar: calendar) == 2)
        #expect(EventCountdown(event(date(3, 29))).days(from: date(3, 28), calendar: calendar) == 1)
    }

    @Test func goesAwayAfterItsDay() {
        let exam = EventCountdown(event(date(1, 13, 9), "Exam")), trip = EventCountdown(event(date(1, 10), "Trip"))
        #expect(EventCountdown.current([exam, trip], at: date(1, 5), calendar: calendar) == [trip, exam])
        #expect(EventCountdown.current([exam, trip], at: date(1, 13, 23), calendar: calendar) == [exam])
        #expect(EventCountdown.current([exam, trip], at: date(1, 14), calendar: calendar).isEmpty)
    }

    @Test func onlyCountsToAnotherDay() {
        #expect(!EventCountdown.canCount(to: event(date(1, 5, 18)), from: date(1, 5, 9), calendar: calendar))
        #expect(!EventCountdown.canCount(to: event(date(1, 4)), from: date(1, 5, 9), calendar: calendar))
        #expect(EventCountdown.canCount(to: event(date(1, 6)), from: date(1, 5, 23), calendar: calendar))
    }

    @Test func survivesALaunch() throws {
        var exam = event(date(1, 13, 9))
        exam.color = .init(red: 1, green: 0.5, blue: 0)
        let countdowns = [EventCountdown(exam)]
        #expect(try JSONDecoder().decode([EventCountdown].self, from: JSONEncoder().encode(countdowns)) == countdowns)
    }
}
