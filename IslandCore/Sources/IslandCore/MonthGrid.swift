import Foundation

/// One month as a grid that begins with the first day of the week of the user.
public struct MonthGrid: Equatable, Sendable {
    /// Its first day.
    public let start: Date
    /// The first day of the month after it.
    public let end: Date
    /// Seven places in every row. Days of the months around it stay empty.
    public let weeks: [[Date?]]

    public init(containing date: Date, calendar: Calendar) {
        let month = calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: calendar.startOfDay(for: date), duration: 0)
        start = month.start
        end = month.end
        let count = calendar.range(of: .day, in: .month, for: date)?.count ?? 0
        let blanks = (calendar.component(.weekday, from: month.start) - calendar.firstWeekday + 7) % 7
        var places: [Date?] = Array(repeating: nil, count: blanks)
        places += (0..<count).map { calendar.date(byAdding: .day, value: $0, to: month.start) }
        places += Array(repeating: nil, count: (7 - places.count % 7) % 7)
        weeks = stride(from: 0, to: places.count, by: 7).map { Array(places[$0..<$0 + 7]) }
    }

    public func contains(_ date: Date) -> Bool { start <= date && date < end }

    /// The month so many months later, or earlier.
    public func moved(by months: Int, calendar: Calendar) -> MonthGrid {
        MonthGrid(containing: calendar.date(byAdding: .month, value: months, to: start) ?? start, calendar: calendar)
    }

    /// Names of the columns, sorted like the days.
    public static func columns(_ symbols: [String], calendar: Calendar) -> [String] {
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }
}
