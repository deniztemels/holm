import Foundation
import Testing
@testable import IslandCore

struct MonthGridTests {
    private func calendar(firstWeekday: Int) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Istanbul"))
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ calendar: Calendar) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 15)))
    }

    /// December 2026 begins on a Tuesday.
    @Test(arguments: [(2, 1, 5), (1, 2, 5)]) func beginsBelowTheRightWeekday(firstWeekday: Int, blanks: Int, rows: Int) throws {
        let calendar = try calendar(firstWeekday: firstWeekday)
        let grid = try MonthGrid(containing: date(2026, 12, 25, calendar), calendar: calendar)
        #expect(grid.weeks.count == rows)
        #expect(grid.weeks.allSatisfy { $0.count == 7 })
        #expect(grid.weeks[0].prefix { $0 == nil }.count == blanks)
        let days = grid.weeks.joined().compactMap(\.self).map { calendar.component(.day, from: $0) }
        #expect(days == Array(1...31))
    }

    /// February 2027 begins on a Monday and fills four rows exactly.
    @Test func aFullMonthHasNoEmptyRow() throws {
        let calendar = try calendar(firstWeekday: 2)
        let grid = try MonthGrid(containing: date(2027, 2, 10, calendar), calendar: calendar)
        #expect(grid.weeks.count == 4)
        #expect(!grid.weeks.joined().contains(nil))
    }

    @Test func movesOverTheEndOfAYear() throws {
        let calendar = try calendar(firstWeekday: 2)
        let december = try MonthGrid(containing: date(2026, 12, 31, calendar), calendar: calendar)
        let january = december.moved(by: 1, calendar: calendar)
        #expect(january.start == december.end)
        #expect(january.moved(by: -1, calendar: calendar) == december)
        #expect(try january.contains(date(2027, 1, 31, calendar)))
        #expect(try !december.contains(date(2027, 1, 1, calendar)))
    }

    @Test func columnsFollowTheFirstDayOfTheWeek() throws {
        let symbols = ["S", "M", "T", "W", "T", "F", "Sa"]
        #expect(try MonthGrid.columns(symbols, calendar: calendar(firstWeekday: 2)) == ["M", "T", "W", "T", "F", "Sa", "S"])
        #expect(try MonthGrid.columns(symbols, calendar: calendar(firstWeekday: 1)) == symbols)
    }
}
