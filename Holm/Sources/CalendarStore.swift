import AppKit
import EventKit
import IslandCore

/// Reads the calendar once the user allowed it, and never asks on its own.
@Observable
final class CalendarStore {
    enum Access { case notAsked, denied, allowed }
    private static let countdownsKey = "countdowns"
    private static let monthKey = "showsWeekOnly"

    private(set) var access = Access.notAsked
    private(set) var events: [CalendarEvent] = [] {
        didSet { if events != oldValue { onChange?(CalendarEvent.activities(for: events)) } }
    }
    /// The month that is open on the calendar page. Only looked up while somebody sees it.
    private(set) var month: MonthGrid?
    private(set) var monthEvents: [CalendarEvent] = []
    /// The event that somebody looks at.
    private(set) var detail: CalendarEvent?
    /// Whether the calendar page opens with the whole month.
    private(set) var prefersMonth = true
    /// Months that were read since the last change. Going back to one is then immediate.
    @ObservationIgnored private var readMonths: [Date: [CalendarEvent]] = [:]
    @ObservationIgnored private var reading: Task<Void, Never>?
    /// The days until a few events, chosen with a right click.
    private(set) var countdowns: [EventCountdown] = [] {
        didSet { if countdowns != oldValue { defaults.set(try? JSONEncoder().encode(countdowns), forKey: Self.countdownsKey) } }
    }
    /// The event under the pointer, also when it is the line of a countdown. The menu of a right click is about it.
    @ObservationIgnored var hovered: EventCountdown?
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    /// Reading is allowed from everywhere.
    @ObservationIgnored private nonisolated(unsafe) let store = EKEventStore()
    private let refreshes = Schedule()
    @ObservationIgnored private let isLive: Bool
    @ObservationIgnored private let defaults: UserDefaults

    /// Without `isLive` the real calendar is never touched. Pictures use that.
    init(isLive: Bool = true, defaults: UserDefaults = .standard) {
        self.isLive = isLive
        self.defaults = defaults
        prefersMonth = !defaults.bool(forKey: Self.monthKey)
        countdowns = defaults.data(forKey: Self.countdownsKey).flatMap { try? JSONDecoder().decode([EventCountdown].self, from: $0) } ?? []
    }

    func start() {
        guard isLive else { return }
        updateAccess()
        NotificationCenter.default.listen(for: .EKEventStoreChanged) { [weak self] in self?.refresh() }
        // Edits arrive as notifications. This only moves the window along.
        refreshes.every(1800, tolerance: 300) { [weak self] in self?.refresh() }
    }

    /// Runs only after the user pressed Allow.
    func requestAccess() {
        guard isLive else { return }
        Task {
            _ = try? await store.requestFullAccessToEvents()
            updateAccess()
            refresh()
        }
    }

    func updateAccess() {
        guard isLive else { return }
        access = switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .allowed
        case .notDetermined: .notAsked
        default: .denied
        }
    }

    /// Nothing closes it again.
    func show(_ month: MonthGrid?) {
        self.month = month
        readMonth()
    }

    /// The user's choice between the month and the next days.
    func prefersMonth(_ isOn: Bool) {
        prefersMonth = isOn
        defaults.set(!isOn, forKey: Self.monthKey)
    }

    func look(at event: CalendarEvent) { detail = event }

    /// Returns whether there was one to leave.
    @discardableResult
    func leaveDetail() -> Bool {
        guard detail != nil else { return false }
        detail = nil
        return true
    }

    /// Apple's Calendar shows the event itself, with everything that can be done with it.
    func openInCalendar(_ event: CalendarEvent) {
        let time = event.start.formatted(.iso8601.year().month().day().dateSeparator(.omitted).time(includingFractionalSeconds: false).timeSeparator(.omitted).timeZone(separator: .omitted))
        let source = event.source?.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
        if let source, let url = URL(string: "ical://ekevent/\(event.details.repeats ? "\(time)/" : "")\(source)?method=show&options=more"), NSWorkspace.shared.open(url) { return }
        if let calendar = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") { NSWorkspace.shared.open(calendar) }
    }

    /// While the same month is read again, it keeps what it shows.
    private func readMonth(isAgain: Bool = false) {
        reading?.cancel()
        guard let month else { return monthEvents = [] }
        guard isLive else { return monthEvents = events }
        guard access == .allowed else { return }
        if let known = readMonths[month.start] { return monthEvents = known }
        // The next days are known already. The rest follows a moment later, and nobody has to wait for it.
        if !isAgain || monthEvents.isEmpty { monthEvents = events }
        reading = Task {
            let found = await Self.events(in: store, from: month.start, to: month.end)
            guard !Task.isCancelled else { return }
            readMonths[month.start] = found
            monthEvents = found
        }
    }

    /// A full calendar takes a while, which must not hold up an animation.
    @concurrent private nonisolated static func events(in store: EKEventStore, from start: Date, to end: Date) async -> [CalendarEvent] {
        store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: nil)).map(CalendarEvent.init)
    }

    // MARK: Countdowns

    func isCounting(to countdown: EventCountdown) -> Bool { countdowns.contains { $0.id == countdown.id } }

    func toggle(_ countdown: EventCountdown) {
        var changed = EventCountdown.current(countdowns, at: .now, calendar: .current)
        if isCounting(to: countdown) {
            changed.removeAll { $0.id == countdown.id }
        } else if changed.count < EventCountdown.limit {
            changed.append(countdown)
        }
        countdowns = EventCountdown.current(changed, at: .now, calendar: .current)
    }

    /// An exam may be moved. One that cannot be found stays, because a calendar that is just loading looks the same.
    private func refreshCountdowns() {
        guard !countdowns.isEmpty else { return }
        let moved = countdowns.map { countdown in
            // For a repeated event the calendar would name the first one.
            guard let source = countdown.source, let event = store.event(withIdentifier: source), !event.hasRecurrenceRules else { return countdown }
            return EventCountdown(CalendarEvent(event))
        }
        countdowns = EventCountdown.current(moved, at: .now, calendar: .current)
    }

    private func refresh() {
        guard access == .allowed else { return }
        // The seven days of the calendar page.
        let start = Calendar.current.startOfDay(for: .now)
        let predicate = store.predicateForEvents(withStart: start, end: start + 7 * 24 * 3600, calendars: nil)
        events = store.events(matching: predicate).map(CalendarEvent.init)
        readMonths = [:]
        readMonth(isAgain: true)
        refreshCountdowns()
    }

    #if DEBUG
    func show(_ countdowns: [EventCountdown]) { self.countdowns = countdowns }

    func show(_ events: [CalendarEvent], access: Access) {
        self.access = access
        self.events = events
        detail = nil
        // Pictures have no calendar to read the month from.
        if month != nil { monthEvents = events }
    }
    #endif
}

private extension CalendarEvent {
    nonisolated init(_ event: EKEvent) {
        let isDeclined = event.attendees?.contains { $0.isCurrentUser && $0.participantStatus == .declined } ?? false
        self.init(
            // Repeated events share an identifier.
            id: "\(event.eventIdentifier ?? event.calendarItemIdentifier)-\(event.startDate.timeIntervalSinceReferenceDate)",
            source: event.eventIdentifier,
            title: event.title ?? "Untitled event",
            location: event.location,
            start: event.startDate,
            end: event.endDate,
            isAllDay: event.isAllDay,
            isOff: isDeclined || event.status == .canceled,
            meetingLink: MeetingLink.find(in: [event.url?.absoluteString, event.location, event.notes]),
            color: event.calendar?.color.flatMap(RGB.init),
            details: Details(calendar: event.calendar?.title, notes: event.notes, people: event.attendees?.count ?? 0, repeats: event.hasRecurrenceRules)
        )
    }
}

extension CalendarEvent.RGB {
    nonisolated init?(_ color: NSColor) {
        guard let color = color.usingColorSpace(.sRGB) else { return nil }
        self.init(red: color.redComponent, green: color.greenComponent, blue: color.blueComponent)
    }
}
