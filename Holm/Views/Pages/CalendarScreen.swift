import IslandCore
import SwiftUI

/// Seven days along the top and the plan of the chosen one below, first the events and then the reminders.
struct CalendarScreen: View {
    var store: CalendarStore
    var reminders: ReminderStore
    @State private var chosenDay = Calendar.current.startOfDay(for: .now)

    var body: some View {
        let now = Date.now
        let dueNow = due(on: chosenDay, now: now)

        VStack(spacing: 14) {
            HStack(spacing: 0) {
                ForEach(CalendarEvent.days(from: now, calendar: .current), id: \.self) { day in
                    DayButton(day: day, isChosen: day == chosenDay, colors: colors(on: day, now: now)) { chosenDay = day }
                }
            }
            ZStack(alignment: .top) {
                VStack(spacing: 8) {
                    if store.access != .allowed { CalendarAccess(store: store) }
                    if store.access == .allowed || !dueNow.isEmpty {
                        DayPlan(events: agenda(on: chosenDay, now: now), reminders: dueNow, done: reminders.done, now: now, toggle: reminders.toggle)
                    }
                    if store.access == .allowed, reminders.access == .notAsked, Calendar.current.isDateInToday(chosenDay) {
                        ReminderAccess(store: reminders)
                    }
                }
                .id(chosenDay)
                .transition(.blurReplace)
            }
        }
        .animation(IslandMotion.page, value: chosenDay)
        .animation(IslandMotion.contentIn, value: dueNow)
    }

    private func due(on day: Date, now: Date) -> [Reminder] {
        guard reminders.access == .allowed else { return [] }
        return Reminder.agenda(on: day, in: reminders.reminders, now: now, calendar: .current)
    }

    private func colors(on day: Date, now: Date) -> [Color] {
        agenda(on: day, now: now).map(\.tint) + due(on: day, now: now).map(\.tint)
    }

    private func agenda(on day: Date, now: Date) -> [CalendarEvent] {
        CalendarEvent.agenda(on: day, in: store.events, now: now, calendar: .current)
    }
}

private struct DayPlan: View {
    private static let rowHeight = 50.0
    /// The cut row at the end says that there is more to scroll to.
    private static let visibleRows = 3.5

    var events: [CalendarEvent]
    var reminders: [Reminder]
    var done: Set<String>
    var now: Date
    var toggle: (String) -> Void

    var body: some View {
        if events.isEmpty, reminders.isEmpty {
            Text("Nothing planned")
                .font(.islandTitle)
                .foregroundStyle(Color.islandSecondary)
                .frame(maxWidth: .infinity, minHeight: 40)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(events) { row(EventRow(event: $0, now: now)) }
                    ForEach(reminders) { reminder in
                        row(ReminderRow(reminder: reminder, now: now, isDone: done.contains(reminder.id)) { toggle(reminder.id) })
                            .transition(.blurReplace)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(Double(events.count + reminders.count), Self.visibleRows) * Self.rowHeight)
        }
    }

    private func row(_ content: some View) -> some View {
        content
            .padding(.horizontal, 10)
            .frame(height: Self.rowHeight - 4)
            .smoked(in: .rect(cornerRadius: 16), 0.3)
            .padding(.vertical, 2)
    }
}

private struct DayButton: View {
    var day: Date
    var isChosen: Bool
    /// One for every event and reminder.
    var colors: [Color]
    var action: () -> Void
    @State private var isHovered = false

    private var isToday: Bool { Calendar.current.isDateInToday(day) }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                // The interface is English only.
                Text(day.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: "en_US"))))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isToday ? AnyShapeStyle(Color.islandCalendar) : AnyShapeStyle(Color.islandSecondary))
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(isChosen ? .black : isToday ? .islandCalendar : .primary)
                    .frame(width: 36, height: 36)
                    .background {
                        Circle()
                            .fill(isToday ? Color.islandCalendar : .white)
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
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "en_US"))))
        .accessibilityValue(colors.isEmpty ? "" : colors.count == 1 ? "1 entry" : "\(colors.count) entries")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
