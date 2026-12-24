import IslandCore
import SwiftUI

/// The date of today, large like on an iPhone, with the next six days beside it.
/// Another click on it opens the whole month there. Below is the plan of the chosen day, first the events and then the reminders.
struct CalendarScreen: View {
    var store: CalendarStore
    var reminders: ReminderStore
    @State private var chosenDay = Calendar.current.startOfDay(for: .now)

    var body: some View {
        let now = Date.now
        let dueNow = due(on: chosenDay, now: now)
        let days = CalendarEvent.days(from: now, calendar: .current)
        let countdowns = store.access == .allowed ? EventCountdown.current(store.countdowns, at: now, calendar: .current) : []

        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 14) {
                if let today = days.first {
                    TodayButton(day: today, isChosen: today == chosenDay, showsMonth: store.month != nil, entries: colors(on: today, now: now).count) {
                        pressToday(today)
                    }
                }
                ZStack(alignment: .top) {
                    if let month = store.month {
                        MonthView(month: month, chosenDay: chosenDay, colors: { colors(on: $0, now: now) }, choose: { chosenDay = $0 }, move: move)
                            .transition(.blurReplace)
                    } else {
                        HStack(spacing: 0) {
                            ForEach(days.dropFirst(), id: \.self) { day in
                                DayButton(day: day, isChosen: day == chosenDay, colors: colors(on: day, now: now)) { chosenDay = day }
                            }
                        }
                        // In the middle of the large date. The date itself stays where it is when the month opens.
                        .padding(.top, 13)
                        .transition(.blurReplace)
                    }
                }
            }
            ZStack(alignment: .top) {
                VStack(spacing: 8) {
                    if store.access != .allowed { CalendarAccess(store: store) }
                    if store.access == .allowed || !dueNow.isEmpty {
                        DayPlan(store: store, events: agenda(on: chosenDay, now: now), reminders: dueNow, done: reminders.done, now: now, toggle: reminders.toggle)
                    }
                    if store.access == .allowed, reminders.access == .notAsked, Calendar.current.isDateInToday(chosenDay) {
                        ReminderAccess(store: reminders)
                    }
                }
                .id(chosenDay)
                .transition(.blurReplace)
            }
            if !countdowns.isEmpty {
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
        .animation(IslandMotion.contentIn, value: dueNow)
        .animation(IslandMotion.contentIn, value: countdowns)
        .onAppear { show(nil) }
        .onDisappear { show(nil) }
    }

    /// First back to today, and from there the month opens and closes.
    private func pressToday(_ today: Date) {
        if chosenDay == today {
            show(store.month == nil ? MonthGrid(containing: today, calendar: .current) : nil)
        } else {
            if let month = store.month, !month.contains(today) { show(MonthGrid(containing: today, calendar: .current)) }
            chosenDay = today
        }
    }

    /// As on an iPhone another month begins with its first day, and this one with today.
    private func move(by months: Int) {
        guard let month = store.month?.moved(by: months, calendar: .current) else { return }
        show(month)
        chosenDay = month.contains(.now) ? Calendar.current.startOfDay(for: .now) : month.start
    }

    private func show(_ month: MonthGrid?) {
        store.show(month)
        reminders.look(until: month?.end)
    }

    private func due(on day: Date, now: Date) -> [Reminder] {
        guard reminders.access == .allowed else { return [] }
        return Reminder.agenda(on: day, in: reminders.reminders, now: now, calendar: .current)
    }

    private func colors(on day: Date, now: Date) -> [Color] {
        agenda(on: day, now: now).map(\.tint) + due(on: day, now: now).map(\.tint)
    }

    private func agenda(on day: Date, now: Date) -> [CalendarEvent] {
        // Only today loses what is over. A day of the month that has passed still shows what was there.
        CalendarEvent.agenda(
            on: day, in: store.month == nil ? store.events : store.monthEvents,
            now: Calendar.current.isDate(day, inSameDayAs: now) ? now : day, calendar: .current
        )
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
                LazyVStack(spacing: 0) {
                    ForEach(events) { event in
                        row(EventRow(event: event, now: now, markWidth: reminders.isEmpty ? nil : ReminderRow.markWidth))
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

/// Weekday and date as on the Calendar icon. It always shows today.
private struct TodayButton: View {
    var day: Date
    var isChosen: Bool
    var showsMonth: Bool
    var entries: Int
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: -4) {
                Text(day.weekdayName(.wide))
                    .font(.islandTitle)
                    .overlay(alignment: .trailing) {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .rotationEffect(.degrees(showsMonth ? 180 : 0))
                            .offset(x: 14, y: 1)
                            .opacity(isHovered && isChosen ? 1 : 0)
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(Color.islandCalendar)
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.system(size: 62, weight: .regular))
                    .monospacedDigit()
                    .kerning(-2)
                    // A large digit brings more room on its left than the small word above it.
                    .padding(.leading, -3)
                    .opacity(isChosen || isHovered ? 1 : 0.6)
            }
            .fixedSize()
            .frame(minWidth: 84, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .keyboardReachable(in: .rect(cornerRadius: 14), action: action)
        .help(isChosen ? showsMonth ? "Hide the month" : "Show the month" : "Back to today")
        .accessibilityLabel("Today, \(day.spokenDay)")
        .accessibilityValue(entries.spokenEntries)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// The whole month beside the large date. Nothing lies behind it.
private struct MonthView: View {
    private static let letters = MonthGrid.columns(["S", "M", "T", "W", "T", "F", "S"], calendar: .current)

    var month: MonthGrid
    var chosenDay: Date
    var colors: (Date) -> [Color]
    var choose: (Date) -> Void
    var move: (Int) -> Void

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                Text(month.start.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "en_US"))))
                    .font(.islandTitle)
                    .contentTransition(.numericText())
                    .padding(.leading, 11)
                Spacer(minLength: 0)
                GlyphButton(title: "Previous Month", symbol: "chevron.left", glyph: 13, size: 26) { move(-1) }
                GlyphButton(title: "Next Month", symbol: "chevron.right", glyph: 13, size: 26) { move(1) }
            }
            .fontWeight(.semibold)
            // On one line with the weekday beside it.
            .frame(height: 18)
            .padding(.bottom, 4)
            HStack(spacing: 0) {
                ForEach(Array(Self.letters.enumerated()), id: \.offset) { _, letter in
                    Text(letter)
                        .frame(maxWidth: .infinity)
                }
            }
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(Color.islandSecondary)
            .accessibilityHidden(true)
            VStack(spacing: 0) {
                ForEach(Array(month.weeks.enumerated()), id: \.offset) { _, week in
                    HStack(spacing: 0) {
                        ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                            if let day {
                                MonthDay(day: day, isChosen: day == chosenDay, colors: colors(day)) { choose(day) }
                            } else {
                                Color.clear
                                    .frame(maxWidth: .infinity, maxHeight: 1)
                            }
                        }
                    }
                }
            }
            .id(month.start)
            .transition(.blurReplace)
        }
    }
}

private struct MonthDay: View {
    var day: Date
    var isChosen: Bool
    var colors: [Color]
    var action: () -> Void
    @State private var isHovered = false

    private var isToday: Bool { Calendar.current.isDateInToday(day) }
    private var isWeekend: Bool { Calendar.current.isDateInWeekend(day) }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(isChosen ? .black : isToday ? .islandCalendar : isWeekend ? .islandSecondary : .primary)
                    .frame(width: 23, height: 23)
                    .background {
                        Circle()
                            .fill(isToday ? Color.islandCalendar : .white)
                            .scaleEffect(isChosen ? 1 : 0.4)
                            .opacity(isChosen ? 1 : 0)
                    }
                    .background(.controlFill(isHovered ? .control : .clear), in: .circle)
                HStack(spacing: 2) {
                    ForEach(Array(colors.prefix(3).enumerated()), id: \.offset) { _, color in
                        Circle()
                            .fill(color)
                            .frame(width: 4, height: 4)
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .keyboardReachable(in: .rect(cornerRadius: 10), action: action)
        .accessibilityLabel(day.spokenDay)
        .accessibilityValue(colors.count.spokenEntries)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

private struct DayButton: View {
    var day: Date
    var isChosen: Bool
    /// One for every event and reminder.
    var colors: [Color]
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(day.weekdayName(.abbreviated))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.islandSecondary)
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(isChosen ? .black : .primary)
                    .frame(width: 34, height: 34)
                    .background {
                        Circle()
                            .fill(.white)
                            .scaleEffect(isChosen ? 1 : 0.4)
                            .opacity(isChosen ? 1 : 0)
                    }
                    .background(.controlFill(isHovered ? .control : .clear), in: .circle)
                HStack(spacing: 3) {
                    ForEach(Array(colors.prefix(3).enumerated()), id: \.offset) { _, color in
                        Circle()
                            .fill(color)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .keyboardReachable(in: .rect(cornerRadius: 14), action: action)
        .accessibilityLabel(day.spokenDay)
        .accessibilityValue(colors.count.spokenEntries)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// The interface is English only.
private extension Date {
    func weekdayName(_ width: Date.FormatStyle.Symbol.Weekday) -> String {
        formatted(.dateTime.weekday(width).locale(Locale(identifier: "en_US")))
    }

    var spokenDay: String { formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "en_US"))) }
}

private extension Int {
    var spokenEntries: String { self == 0 ? "" : self == 1 ? "1 entry" : "\(self) entries" }
}
