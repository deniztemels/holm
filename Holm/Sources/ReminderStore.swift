import AppKit
import EventKit
import IslandCore

/// Reads open reminders once the user allowed it. Changes one thing only: what the user ticks off is done.
@Observable
final class ReminderStore {
    /// Long enough to see the check mark, and to take it back.
    private static let grace = 1.6

    private(set) var access = CalendarStore.Access.notAsked
    private(set) var reminders: [Reminder] = [] {
        didSet { if reminders != oldValue { tell() } }
    }
    /// Ticked off here. They stay in sight for a moment.
    private(set) var done: Set<String> = [] {
        didSet { if done != oldValue { tell() } }
    }
    /// How far ahead somebody looks, beyond the next seven days.
    @ObservationIgnored private var horizon: Date?
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored private let store = EKEventStore()
    private let refreshes = Schedule()
    @ObservationIgnored private var completions: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private let isLive: Bool

    /// Without `isLive` the real reminders are never touched. Pictures use that.
    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive else { return }
        updateAccess()
        NotificationCenter.default.listen(for: .EKEventStoreChanged) { [weak self] in Task { await self?.refresh() } }
        // Edits arrive as notifications. This only moves the window along.
        refreshes.every(1800, tolerance: 300) { [weak self] in await self?.refresh() }
    }

    /// Runs only after the user pressed Allow.
    func requestAccess() {
        guard isLive else { return }
        Task {
            _ = try? await store.requestFullAccessToReminders()
            updateAccess()
            await refresh()
        }
    }

    func updateAccess() {
        guard isLive else { return }
        access = switch EKEventStore.authorizationStatus(for: .reminder) {
        case .fullAccess: .allowed
        case .notDetermined: .notAsked
        default: .denied
        }
    }

    /// Asks macOS if nobody did before, and tells the answer.
    func askAccess() async -> Bool {
        guard isLive else { return access == .allowed }
        updateAccess()
        if access == .notAsked {
            _ = try? await store.requestFullAccessToReminders()
            updateAccess()
            await refresh()
        }
        return access == .allowed
    }

    /// Goes to the list that the user chose for new reminders. Returns whether it was saved.
    func add(_ title: String, due: Date, hasTime: Bool) async -> Bool {
        guard access == .allowed else { return false }
        guard isLive else {
            reminders.append(Reminder(id: UUID().uuidString, title: title, due: due, hasTime: hasTime))
            return true
        }
        guard let list = store.defaultCalendarForNewReminders() ?? store.calendars(for: .reminder).first(where: \.allowsContentModifications) else { return false }
        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.calendar = list
        // Without an hour it belongs to the whole day.
        reminder.dueDateComponents = Calendar.current.dateComponents(hasTime ? [.year, .month, .day, .hour, .minute] : [.year, .month, .day], from: due)
        // The time alone would not ring on the phone.
        if hasTime { reminder.addAlarm(EKAlarm(absoluteDate: due)) }
        do { try store.save(reminder, commit: true) } catch { return false }
        await refresh()
        return true
    }

    /// Nothing means the next seven days again.
    func look(until date: Date?) {
        guard date != horizon else { return }
        horizon = date
        if isLive { Task { await refresh() } }
    }

    /// A second click takes it back.
    func toggle(_ id: String) {
        if done.contains(id) {
            completions.removeValue(forKey: id)?.cancel()
            done.remove(id)
        } else {
            done.insert(id)
            completions[id] = Task {
                try? await Task.sleep(for: .seconds(Self.grace))
                guard !Task.isCancelled else { return }
                await complete(id)
            }
        }
    }

    /// From the island, where the row leaves at once.
    func complete(_ id: String) async {
        completions.removeValue(forKey: id)?.cancel()
        done.insert(id)
        if isLive {
            if let reminder = store.calendarItem(withIdentifier: id) as? EKReminder {
                reminder.isCompleted = true
                try? store.save(reminder, commit: true)
            }
            // What could not be saved comes back.
            await refresh()
        } else {
            reminders.removeAll { $0.id == id }
        }
        done.remove(id)
    }

    private func refresh() async {
        guard access == .allowed else { return }
        let end = max(Calendar.current.startOfDay(for: .now) + 7 * 24 * 3600, horizon ?? .distantPast)
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: end, calendars: nil)
        // The answer comes on another thread, and its objects must not leave it.
        reminders = await withCheckedContinuation { continuation in
            store.fetchReminders(matching: predicate) { @Sendable found in
                continuation.resume(returning: (found ?? []).compactMap(Reminder.init))
            }
        }
    }

    private func tell() {
        onChange?(Reminder.activities(for: reminders.filter { !done.contains($0.id) }))
    }

    #if DEBUG
    func show(_ reminders: [Reminder], done: Set<String> = [], access: CalendarStore.Access) {
        self.access = access
        self.done = done
        self.reminders = reminders
    }
    #endif
}

private extension Reminder {
    nonisolated init?(_ reminder: EKReminder) {
        guard let components = reminder.dueDateComponents, let due = Calendar.current.date(from: components) else { return nil }
        self.init(
            id: reminder.calendarItemIdentifier, title: reminder.title ?? "Untitled reminder", due: due, hasTime: components.hour != nil,
            color: reminder.calendar?.color.flatMap(CalendarEvent.RGB.init)
        )
    }
}
