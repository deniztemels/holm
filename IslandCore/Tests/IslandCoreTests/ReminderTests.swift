import Foundation
import Testing
@testable import IslandCore

struct ReminderTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return calendar
    }()
    private var today: Date { calendar.date(from: DateComponents(year: 2026, month: 3, day: 10))! }
    private var noon: Date { today + 12 * 3600 }

    private func reminder(_ title: String, _ due: Date, hasTime: Bool = true) -> Reminder {
        Reminder(id: title, title: title, due: due, hasTime: hasTime)
    }

    @Test func todayAlsoHasWhatWasMissed() {
        let list = [
            reminder("tomorrow", today + 30 * 3600), reminder("evening", today + 20 * 3600),
            reminder("last week", today - 7 * 24 * 3600), reminder("today", today, hasTime: false)
        ]
        #expect(Reminder.agenda(on: today, in: list, now: noon, calendar: calendar).map(\.title) == ["last week", "today", "evening"])
        #expect(Reminder.agenda(on: today + 24 * 3600, in: list, now: noon, calendar: calendar).map(\.title) == ["tomorrow"])
        #expect(Reminder.agenda(on: today + 48 * 3600, in: list, now: noon, calendar: calendar).isEmpty)
    }

    @Test func aDayIsNotOverdueBeforeItsEnd() {
        #expect(!reminder("a", today, hasTime: false).isOverdue(at: noon, calendar: calendar))
        #expect(reminder("a", today - 24 * 3600, hasTime: false).isOverdue(at: noon, calendar: calendar))
        #expect(reminder("a", noon - 60).isOverdue(at: noon, calendar: calendar))
        #expect(!reminder("a", noon + 60).isOverdue(at: noon, calendar: calendar))
    }

    @Test func onlyATimeCanCall() throws {
        let activities = Reminder.activities(for: [reminder("day", today, hasTime: false), reminder("time", noon)])
        let activity = try #require(activities.first)
        #expect(activities.count == 1)
        #expect(activity.action == .completeReminder("time"))
        #expect([-1.0, 0, 299, 300].map { activity.isVisible(at: noon + $0) } == [false, true, true, false])
    }
}
