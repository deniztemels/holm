import Foundation

/// The days until an event that somebody waits for, such as an exam.
/// Kept with its title, because the calendar page only knows the next days.
public struct EventCountdown: Codable, Identifiable, Equatable, Sendable {
    /// More would be another list.
    public static let limit = 3

    /// The same as of the event.
    public var id: String
    /// Finds the event again after it was moved.
    public var source: String?
    public var title: String
    public var date: Date
    public var color: CalendarEvent.RGB?

    public init(_ event: CalendarEvent) {
        id = event.id
        source = event.source
        title = event.title
        date = event.start
        color = event.color
    }

    /// Nights until the day, whatever the time. Zero on the day itself.
    public func days(from now: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)).day ?? 0
    }

    public func remaining(from now: Date, calendar: Calendar) -> String {
        switch days(from: now, calendar: calendar) {
        case ...0: "today"
        case 1: "tomorrow"
        case let days: "\(days) days"
        }
    }

    /// For an event of today there is nothing to count.
    public static func canCount(to event: CalendarEvent, from now: Date, calendar: Calendar) -> Bool {
        EventCountdown(event).days(from: now, calendar: calendar) > 0
    }

    /// The next one first, and none whose day is over.
    public static func current(_ countdowns: [EventCountdown], at now: Date, calendar: Calendar) -> [EventCountdown] {
        countdowns.filter { $0.days(from: now, calendar: calendar) >= 0 }.sorted { ($0.date, $0.id) < ($1.date, $1.id) }
    }
}
