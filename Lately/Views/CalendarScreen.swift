import IslandCore
import SwiftUI

/// Seven days along the top and the plan of the chosen one below.
struct CalendarScreen: View {
    var store: CalendarStore
    @State private var chosenDay = Calendar.current.startOfDay(for: .now)

    var body: some View {
        let now = Date.now
        let agenda = agenda(on: chosenDay, now: now)

        VStack(spacing: 14) {
            HStack(spacing: 0) {
                ForEach(CalendarEvent.days(from: now, calendar: .current), id: \.self) { day in
                    DayButton(day: day, isChosen: day == chosenDay, events: self.agenda(on: day, now: now)) { chosenDay = day }
                }
            }
            ZStack(alignment: .top) {
                if store.access == .allowed {
                    EventList(events: agenda, now: now)
                        .id(chosenDay)
                        .transition(.blurReplace)
                } else {
                    CalendarAccess(store: store)
                }
            }
        }
        .animation(IslandMotion.page, value: chosenDay)
    }

    private func agenda(on day: Date, now: Date) -> [CalendarEvent] {
        CalendarEvent.agenda(on: day, in: store.events, now: now, calendar: .current)
    }
}

private struct EventList: View {
    private static let rowHeight = 50.0
    /// The cut row at the end says that there is more to scroll to.
    private static let visibleRows = 3.5

    var events: [CalendarEvent]
    var now: Date

    var body: some View {
        if events.isEmpty {
            Text("Nothing planned")
                .font(.islandTitle)
                .foregroundStyle(Color.islandSecondary)
                .frame(maxWidth: .infinity, minHeight: 40)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(events) { event in
                        EventRow(event: event, now: now)
                            .padding(.horizontal, 10)
                            .frame(height: Self.rowHeight - 4)
                            .smoked(in: .rect(cornerRadius: 16), 0.3)
                            .padding(.vertical, 2)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(Double(events.count), Self.visibleRows) * Self.rowHeight)
        }
    }
}

/// Offers to show the calendar, or explains how to allow it later.
struct CalendarAccess: View {
    var store: CalendarStore

    var body: some View {
        if store.access == .notAsked {
            HStack(spacing: 12) {
                RowSymbol(symbol: "calendar", tint: .islandCalendar)
                Text("Show your events here")
                    .font(.islandTitle)
                Spacer(minLength: 0)
                TextButton(title: "Allow", isMain: true, color: .islandCalendar, action: store.requestAccess)
            }
        } else {
            Text("To see your events, allow Lately in System Settings › Privacy & Security › Calendars.")
                .font(.islandDetail)
                .foregroundStyle(Color.islandSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

extension CalendarEvent {
    var tint: Color { color.map { Color($0) } ?? .islandCalendar }
}

private struct DayButton: View {
    var day: Date
    var isChosen: Bool
    var events: [CalendarEvent]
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
                    ForEach(events.prefix(3)) { event in
                        Circle()
                            .fill(event.tint)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
        .keyboardReachable(in: .rect(cornerRadius: 14), action: action)
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "en_US"))))
        .accessibilityValue(events.isEmpty ? "" : "\(events.count) events")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

struct EventRow: View {
    var event: CalendarEvent
    var now: Date
    /// Set where the day is not clear from the place.
    var showsDay = false

    private var isRunning: Bool { !event.isAllDay && event.start <= now }

    var body: some View {
        HStack(spacing: 11) {
            Capsule()
                .fill(event.tint)
                .frame(width: 5, height: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text(event.title)
                    .font(.islandTitle)
                Text(event.place.isEmpty ? time : "\(time) · \(event.place)")
                    .font(.islandDetail)
                    .foregroundStyle(isRunning ? AnyShapeStyle(event.tint) : AnyShapeStyle(Color.islandSecondary))
            }
            .lineLimit(1)
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            if let link = event.meetingLink, event.start - CalendarEvent.leadTime <= now {
                TextButton(title: "Join", isMain: true, color: .islandBreak) { NSWorkspace.shared.open(link) }
            }
        }
        .frame(minHeight: 40)
    }

    private var time: String {
        if event.isAllDay { return "All day" }
        let end = event.end.formatted(date: .omitted, time: .shortened)
        if isRunning { return "Now, until \(end)" }
        let isToday = Calendar.current.isDate(event.start, inSameDayAs: now)
        let day = showsDay && !isToday ? event.start.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "en_US"))) + " " : ""
        return "\(day)\(event.start.formatted(date: .omitted, time: .shortened)) – \(end)"
    }
}
