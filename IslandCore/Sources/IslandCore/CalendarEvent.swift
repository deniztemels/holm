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
    /// Only read by whoever opens the event.
    public var details = Details()

    public struct Details: Equatable, Sendable {
        public var calendar: String?
        public var notes: String?
        /// Everybody who was invited, the user included.
        public var people: Int
        public var repeats: Bool

        public init(calendar: String? = nil, notes: String? = nil, people: Int = 0, repeats: Bool = false) {
            self.calendar = calendar
            self.notes = notes.flatMap(Self.tidied)
            self.people = people
            self.repeats = repeats
        }

        /// Invitations bring tags, empty lines and whole pages of small print.
        private static func tidied(_ notes: String) -> String? {
            var lines: [String] = []
            for line in notes.prefix(4000).replacing(/<br\s*\/?>/.ignoresCase(), with: "\n").replacing(/<[^>]{1,300}>/, with: "").split(whereSeparator: \.isNewline) {
                let line = line.replacing("&nbsp;", with: " ").replacing("&amp;", with: "&").trimmingCharacters(in: .whitespaces)
                if line.contains(where: { $0.isLetter || $0.isNumber }) { lines.append(line) }
                if lines.count == 12 { break }
            }
            return lines.isEmpty ? nil : lines.joined(separator: "\n")
        }
    }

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
        isAllDay: Bool = false, isOff: Bool = false, meetingLink: URL? = nil, color: RGB? = nil,
        details: Details = Details()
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
        self.details = details
    }

    private var counts: Bool { !isAllDay && !isOff }

    /// Its call is worth a button from the first announcement until the end.
    public func canJoin(at now: Date) -> Bool { meetingLink != nil && start - Self.leadTime <= now && now < end }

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
            start: start - Self.leadTime, end: start, deadline: start, action: meetingLink.map(Activity.Action.join)
        )
    }

    /// Said once more when it begins. Whoever read the first one may have forgotten it since.
    public var beginning: Activity {
        Activity(
            id: "event-now-\(id)-\(start.timeIntervalSinceReferenceDate)", kind: .eventSoon, title: title, detail: place,
            start: start, end: min(start + Self.graceTime, max(end, start + 60)), deadline: start, action: meetingLink.map(Activity.Action.join)
        )
    }

    public static func activities(for events: [CalendarEvent]) -> [Activity] {
        events.filter(\.counts).flatMap { [$0.activity, $0.beginning] }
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

    /// The events of every day between two dates, so a whole month needs only one look at them.
    public static func byDay(_ events: [CalendarEvent], from start: Date, to end: Date, calendar: Calendar) -> [Date: [CalendarEvent]] {
        var days: [Date: [CalendarEvent]] = [:]
        for event in events where !event.isOff && event.start < end {
            var day = calendar.startOfDay(for: max(event.start, start))
            // One that ends at midnight does not reach into the next day.
            let last = min(max(event.end, event.start + 1), end)
            while day < last {
                days[day, default: []].append(event)
                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
            }
        }
        return days
    }

    /// How much of it is over, from zero to one.
    public func progress(at now: Date) -> Double {
        end > start ? (now.timeIntervalSince(start) / end.timeIntervalSince(start)).clamped(to: 0...1) : 1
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
