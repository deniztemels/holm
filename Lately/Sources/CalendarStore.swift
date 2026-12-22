import EventKit
import AppKit
import IslandCore

/// Reads the calendar once the user allowed it, and never asks on its own.
@Observable
final class CalendarStore {
    enum Access { case notAsked, denied, allowed }

    private(set) var access = Access.notAsked
    private(set) var events: [CalendarEvent] = [] {
        didSet { if events != oldValue { onChange?(CalendarEvent.activities(for: events)) } }
    }
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored private let store = EKEventStore()
    @ObservationIgnored private var tasks: [Task<Void, Never>] = []
    @ObservationIgnored private let isLive: Bool

    /// Without `isLive` the real calendar is never touched. Pictures use that.
    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive else { return }
        updateAccess()
        refresh()
        tasks.append(Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: .EKEventStoreChanged).map({ _ in () }) { self?.refresh() }
        })
        tasks.append(Task { [weak self] in
            // Edits arrive as notifications. This only moves the window along.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1800), tolerance: .seconds(300), clock: .continuous)
                self?.refresh()
            }
        })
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

    private func refresh() {
        guard access == .allowed else { return }
        // The seven days of the calendar page.
        let start = Calendar.current.startOfDay(for: .now)
        let predicate = store.predicateForEvents(withStart: start, end: start + 7 * 24 * 3600, calendars: nil)
        events = store.events(matching: predicate).map(CalendarEvent.init)
    }

    #if DEBUG
    func show(_ events: [CalendarEvent], access: Access) {
        self.access = access
        self.events = events
    }
    #endif
}

private extension CalendarEvent {
    init(_ event: EKEvent) {
        let isDeclined = event.attendees?.contains { $0.isCurrentUser && $0.participantStatus == .declined } ?? false
        self.init(
            // Repeated events share an identifier.
            id: "\(event.eventIdentifier ?? event.calendarItemIdentifier)-\(event.startDate.timeIntervalSinceReferenceDate)",
            title: event.title ?? "Untitled event",
            location: event.location,
            start: event.startDate,
            end: event.endDate,
            isAllDay: event.isAllDay,
            isOff: isDeclined || event.status == .canceled,
            meetingLink: MeetingLink.find(in: [event.url?.absoluteString, event.location, event.notes]),
            color: event.calendar?.color.flatMap(RGB.init)
        )
    }
}

private extension CalendarEvent.RGB {
    init?(_ color: NSColor) {
        guard let color = color.usingColorSpace(.sRGB) else { return nil }
        self.init(red: color.redComponent, green: color.greenComponent, blue: color.blueComponent)
    }
}
