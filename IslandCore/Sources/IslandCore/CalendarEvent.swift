import Foundation

/// The few facts the island needs from a calendar entry.
public struct CalendarEvent: Identifiable, Equatable, Sendable {
    public static let leadTime: TimeInterval = 10 * 60
    /// Long enough to still join when running late.
    public static let graceTime: TimeInterval = 5 * 60

    public var id: String
    public var title: String
    public var location: String?
    public var start: Date
    public var end: Date
    public var isAllDay: Bool
    /// Declined by the user or canceled by the organizer.
    public var isOff: Bool
    public var meetingLink: URL?

    public init(
        id: String, title: String, location: String? = nil, start: Date, end: Date,
        isAllDay: Bool = false, isOff: Bool = false, meetingLink: URL? = nil
    ) {
        self.id = id
        self.title = title
        self.location = location
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.isOff = isOff
        self.meetingLink = meetingLink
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

    /// The next event that is not close enough to be an activity yet.
    public static func upcoming(in events: [CalendarEvent], at now: Date) -> CalendarEvent? {
        events
            .filter { $0.counts && $0.start - leadTime > now }
            .min { ($0.start, $0.id) < ($1.start, $1.id) }
    }
}
