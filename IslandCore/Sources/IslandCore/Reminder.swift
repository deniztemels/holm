import Foundation

/// The few facts the island needs from an open reminder. Without a day it has no place in a calendar.
public struct Reminder: Identifiable, Equatable, Sendable {
    /// How long the island keeps talking about one that is due.
    public static let callTime: TimeInterval = 5 * 60

    public var id: String
    public var title: String
    public var due: Date
    /// Many reminders only name a day.
    public var hasTime: Bool
    /// Color of the list it belongs to.
    public var color: CalendarEvent.RGB?

    public init(id: String, title: String, due: Date, hasTime: Bool, color: CalendarEvent.RGB? = nil) {
        self.id = id
        self.title = title
        self.due = due
        self.hasTime = hasTime
        self.color = color
    }

    /// A reminder for a day has all of that day.
    public func isOverdue(at now: Date, calendar: Calendar) -> Bool {
        hasTime ? due < now : due < calendar.startOfDay(for: now)
    }

    /// What is due on a day. Today also has everything that was missed.
    public static func agenda(on day: Date, in reminders: [Reminder], now: Date, calendar: Calendar) -> [Reminder] {
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        let isToday = calendar.isDate(day, inSameDayAs: now)
        return reminders
            .filter { $0.due < end && ($0.due >= start || isToday) }
            .sorted { ($0.due, $0.title, $0.id) < ($1.due, $1.title, $1.id) }
    }

    public static func activities(for reminders: [Reminder]) -> [Activity] {
        reminders.filter(\.hasTime).map {
            Activity(
                // Moving a reminder makes it news again.
                id: "reminder-\($0.id)-\($0.due.timeIntervalSinceReferenceDate)", kind: .reminderDue, title: $0.title, detail: "Reminder", badge: "Due",
                start: $0.due, end: $0.due + callTime, action: .completeReminder($0.id)
            )
        }
    }
}
