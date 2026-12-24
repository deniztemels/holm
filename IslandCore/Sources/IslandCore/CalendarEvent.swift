import Foundation

/// The few facts the island needs from a calendar entry.
public struct CalendarEvent: Identifiable, Equatable, Sendable {
    public static let leadTime: TimeInterval = 10 * 60
    /// Long enough to still join when running late.
    public static let graceTime: TimeInterval = 5 * 60

    public var id: String
    /// The name of the calendar for it. Repeated events share one, and it stays when an event is moved.
    public var source: String?
    public var title: String
    public var location: String?
    public var start: Date
    public var end: Date
    public var isAllDay: Bool
    /// Declined by the user or canceled by the organizer.
    public var isOff: Bool
    public var meetingLink: URL?
    /// Color of the calendar it belongs to.
    public var color: RGB?

    public struct RGB: Codable, Hashable, Sendable {
        public var red: Double
        public var green: Double
        public var blue: Double

        public init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }
    }

    public init(
        id: String, source: String? = nil, title: String, location: String? = nil, start: Date, end: Date,
        isAllDay: Bool = false, isOff: Bool = false, meetingLink: URL? = nil, color: RGB? = nil
    ) {
        self.id = id
        self.source = source
        self.title = title
        self.location = location
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.isOff = isOff
        self.meetingLink = meetingLink
        self.color = color
    }

    private var counts: Bool { !isAllDay && !isOff }

    /// The first line of the location. A bare link is not a place.
    public var place: String {
        let line = location?.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        return trimmed.contains("://") ? "" : trimmed
    }

    public var activity: Activity {
        Activity(
            // Moving an event makes it news again.
            id: "event-\(id)-\(start.timeIntervalSinceReferenceDate)", kind: .eventSoon, title: title, detail: place,
            start: start - Self.leadTime, end: min(start + Self.graceTime, max(end, start + 60)), deadline: start,
            action: meetingLink.map(Activity.Action.join)
        )
    }

    public static func activities(for events: [CalendarEvent]) -> [Activity] {
        events.filter(\.counts).map(\.activity)
    }

    /// What runs now or comes next, without all-day events.
    public static func next(in events: [CalendarEvent], now: Date) -> CalendarEvent? {
        events.filter { $0.counts && $0.end > now }.min { ($0.start, $0.id) < ($1.start, $1.id) }
    }

    /// The days of the strip, today first.
    public static func days(from now: Date, count: Int = 7, calendar: Calendar) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }

    /// What is still ahead on a day, all-day events first. An event that runs past midnight shows on both days.
    public static func agenda(on day: Date, in events: [CalendarEvent], now: Date, calendar: Calendar) -> [CalendarEvent] {
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        return events
            .filter { !$0.isOff && $0.start < end && max($0.end, $0.start + 1) > start && $0.end > now }
            .sorted { ($0.isAllDay ? 0 : 1, $0.start, $0.id) < ($1.isAllDay ? 0 : 1, $1.start, $1.id) }
    }
}
