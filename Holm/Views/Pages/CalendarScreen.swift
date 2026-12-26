import IslandCore
import SwiftUI

/// The date of today, large like on an iPhone, with the month beside it, or only the next six days.
/// Below is the plan of the chosen day, first the events and then the reminders. A click on an event shows all of it.
struct CalendarScreen: View {
    var store: CalendarStore
    var reminders: ReminderStore
    @State private var chosenDay = Calendar.current.startOfDay(for: .now)

    var body: some View {
        let now = Date.now
        let days = CalendarEvent.days(from: now, calendar: .current)
        let book = DayBook(store: store, reminders: reminders, days: days, now: now)
        let dueNow = book.reminders(on: chosenDay)
        let countdowns = store.access == .allowed ? EventCountdown.current(store.countdowns, at: now, calendar: .current) : []
        // It may have been moved or deleted meanwhile.
        let detail = store.detail.flatMap { detail in book.events(on: chosenDay).first { $0.id == detail.id } }

        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 14) {
                if let today = days.first {
                    TodayButton(day: today, isChosen: today == chosenDay, showsMonth: store.month != nil, entries: book.colors(on: today).count) {
                        pressToday(today)
                    }
                }
                ZStack(alignment: .top) {
                    if let month = store.month {
                        MonthView(month: month, chosenDay: chosenDay, colors: book.colors, choose: choose, move: move)
                            .transition(.blurReplace)
                    } else {
                        HStack(spacing: 0) {
                            ForEach(days.dropFirst(), id: \.self) { day in
                                DayButton(day: day, isChosen: day == chosenDay, colors: book.colors(on: day)) { choose(day) }
                            }
                        }
                        // In the middle of the large date. The date itself stays where it is when the month opens.
                        .padding(.top, 13)
                        .transition(.blurReplace)
                    }
                }
            }
            ZStack(alignment: .top) {
                if let detail {
                    EventDetail(event: detail, store: store, now: now)
                        .id(detail.id)
                        .transition(.blurReplace)
                } else {
                    VStack(spacing: 8) {
                        if chosenDay != days.first { DayTitle(day: chosenDay, now: now) }
                        if store.access != .allowed { CalendarAccess(store: store) }
                        if store.access == .allowed || !dueNow.isEmpty {
                            DayPlan(store: store, events: book.events(on: chosenDay), reminders: dueNow, done: reminders.done, now: now, toggle: reminders.toggle)
                        }
                        if store.access == .allowed, reminders.access == .notAsked, chosenDay == days.first {
                            ReminderAccess(store: reminders)
                        }
                    }
                    .id(chosenDay)
                    .transition(.blurReplace)
                }
            }
            if !countdowns.isEmpty, detail == nil {
                VStack(spacing: 6) {
                    ForEach(countdowns) { countdown in
                        CountdownRow(countdown: countdown, now: now, markWidth: dueNow.isEmpty ? nil : ReminderRow.markWidth)
                            .modifier(CountsDays(store: store, countdown: countdown))
                            .transition(.blurReplace)
                    }
                }
                .transition(.blurReplace)
            }
        }
        .animation(IslandMotion.page, value: chosenDay)
        .animation(IslandMotion.page, value: store.month)
        .animation(IslandMotion.page, value: detail)
        .animation(IslandMotion.contentIn, value: dueNow)
        .animation(IslandMotion.contentIn, value: countdowns)
        .onAppear { show(store.prefersMonth ? MonthGrid(containing: .now, calendar: .current) : nil) }
        .onDisappear {
            show(nil)
            store.leaveDetail()
        }
    }

    private func choose(_ day: Date) {
        store.leaveDetail()
        chosenDay = day
    }

    /// First back to today, and from there the month opens and closes.
    private func pressToday(_ today: Date) {
        if chosenDay == today, store.detail == nil, store.month?.contains(today) != false {
            let isOpen = store.month != nil
            store.prefersMonth(!isOpen)
            show(isOpen ? nil : MonthGrid(containing: today, calendar: .current))
        } else {
            if let month = store.month, !month.contains(today) { show(MonthGrid(containing: today, calendar: .current)) }
            choose(today)
        }
    }

    /// As on an iPhone another month begins with its first day, and this one with today.
    private func move(by months: Int) {
        guard let month = store.month?.moved(by: months, calendar: .current) else { return }
        show(month)
        choose(month.contains(.now) ? Calendar.current.startOfDay(for: .now) : month.start)
    }

    private func show(_ month: MonthGrid?) {
        store.show(month)
        reminders.look(until: month?.end)
    }
}

/// Everything on the days that can be seen, sorted once for all of them.
private struct DayBook {
    private let events: [Date: [CalendarEvent]]
    private let due: [Date: [Reminder]]
    private let today: Date
    private let now: Date

    init(store: CalendarStore, reminders: ReminderStore, days: [Date], now: Date) {
        let calendar = Calendar.current
        self.now = now
        today = calendar.startOfDay(for: now)
        let start = store.month?.start ?? today, end = store.month?.end ?? (days.last ?? today) + 26 * 3600
        events = CalendarEvent.byDay(store.month == nil ? store.events : store.monthEvents, from: start, to: end, calendar: calendar)
        var due: [Date: [Reminder]] = [:]
        if reminders.access == .allowed {
            due = Dictionary(grouping: reminders.reminders) { calendar.startOfDay(for: $0.due) }
            // Today also has everything that was missed.
            due[today] = Reminder.agenda(on: today, in: reminders.reminders, now: now, calendar: calendar)
        }
        self.due = due
    }

    /// Only today loses what is over. A day of the month that has passed still shows what was there.
    func events(on day: Date) -> [CalendarEvent] {
        guard let all = events[day] else { return [] }
        return CalendarEvent.agenda(on: day, in: all, now: day == today ? now : day, calendar: .current)
    }

    func reminders(on day: Date) -> [Reminder] {
        (due[day] ?? []).sorted { ($0.due, $0.title, $0.id) < ($1.due, $1.title, $1.id) }
    }

    func colors(on day: Date) -> [Color] {
        // Most days have nothing.
        guard events[day] != nil || due[day] != nil else { return [] }
        return events(on: day).map(\.tint) + reminders(on: day).map(\.tint)
    }
}

/// Which day the plan below is about, because the large date stays with today.
private struct DayTitle: View {
    var day: Date
    var now: Date

    var body: some View {
        HStack(spacing: 6) {
            Text(day.spokenDay)
            Text(distance)
                .foregroundStyle(Color.islandSecondary)
            Spacer(minLength: 0)
        }
        .font(.islandDetail)
        .lineLimit(1)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var distance: String {
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: now), to: day).day ?? 0
        return switch days {
        case 0: "today"
        case 1: "tomorrow"
        case -1: "yesterday"
        case 1...: "in \(days) days"
        default: "\(-days) days ago"
        }
    }
}

private struct DayPlan: View {
    private static let rowHeight = 48.0
    /// The row that fades at the end says that there is more to scroll to.
    private static let visibleRows = 3.5

    var store: CalendarStore
    var events: [CalendarEvent]
    var reminders: [Reminder]
    var done: Set<String>
    var now: Date
    var toggle: (String) -> Void

    private var count: Double { Double(events.count + reminders.count) }
    private var isLong: Bool { count > Self.visibleRows }

    var body: some View {
        if events.isEmpty, reminders.isEmpty {
            Text("Nothing planned")
                .font(.islandTitle)
                .foregroundStyle(Color.islandSecondary)
                .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
        } else {
            ScrollView {
                // Not a lazy one. That holds on to the row it knows when an event arrives above it, and the page opened with its first row cut off.
                VStack(spacing: 0) {
                    ForEach(events) { event in
                        row(EventButton(event: event, now: now, markWidth: reminders.isEmpty ? nil : ReminderRow.markWidth) { store.look(at: event) })
                            .modifier(CountsDays(store: store, countdown: EventCountdown.canCount(to: event, from: now, calendar: .current) ? EventCountdown(event) : nil))
                    }
                    ForEach(reminders) { reminder in
                        row(ReminderRow(reminder: reminder, now: now, isDone: done.contains(reminder.id)) { toggle(reminder.id) })
                            .transition(.blurReplace)
                    }
                }
            }
            .modifier(FadesAtEnd(isLong: isLong))
            .frame(height: min(count, Self.visibleRows) * Self.rowHeight)
        }
    }

    private func row(_ content: some View) -> some View {
        content
            .frame(height: Self.rowHeight)
    }
}

/// Tells the menu of a right click which event it is about, and offers the same to VoiceOver.
private struct CountsDays: ViewModifier {
    var store: CalendarStore
    /// Nothing for an event of today.
    var countdown: EventCountdown?

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .onHover { isHovered in
                if isHovered { store.hovered = countdown } else { leave() }
            }
            .onDisappear(perform: leave)
            .accessibilityActions {
                if let countdown {
                    if store.isCounting(to: countdown) {
                        Button("Stop Counting Down") { store.toggle(countdown) }
                    } else if store.countdowns.count < EventCountdown.limit {
                        Button("Count Down") { store.toggle(countdown) }
                    }
                }
            }
    }

    private func leave() {
        if let countdown, store.hovered?.id == countdown.id { store.hovered = nil }
    }
}
