import IslandCore
import SwiftUI

/// Seven days along the top and the plan of the chosen one below.
struct CalendarScreen: View {
    private static let visibleRows = 3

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
                switch store.access {
                case .notAsked:
                    HStack(spacing: 12) {
                        RowSymbol(symbol: "calendar", tint: .islandCalendar)
                        Text("Show your events here")
                            .font(.islandTitle)
                        Spacer(minLength: 0)
                        TextButton(title: "Allow", isMain: true, color: .islandCalendar, action: store.requestAccess)
                    }
                case .denied:
                    Text("To see your events, allow Lately in System Settings › Privacy & Security › Calendars.")
                        .font(.islandDetail)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .allowed:
                    VStack(spacing: 10) {
                        ForEach(agenda.prefix(Self.visibleRows)) { EventRow(event: $0, now: now) }
                        if agenda.isEmpty {
                            Text("Nothing planned")
                                .font(.islandTitle)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, minHeight: 40)
                        } else if agenda.count > Self.visibleRows {
                            Text("\(agenda.count - Self.visibleRows) more")
                                .font(.islandDetail)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.leading, 16)
                        }
                    }
                    .id(chosenDay)
                    .transition(.blurReplace)
                }
            }
        }
        .animation(IslandMotion.page, value: chosenDay)
    }

    private func agenda(on day: Date, now: Date) -> [CalendarEvent] {
        CalendarEvent.agenda(on: day, in: store.events, now: now, calendar: .current)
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
                    .foregroundStyle(isToday ? AnyShapeStyle(Color.islandCalendar) : AnyShapeStyle(.secondary))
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

private struct EventRow: View {
    var event: CalendarEvent
    var now: Date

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
                    .foregroundStyle(isRunning ? AnyShapeStyle(event.tint) : AnyShapeStyle(.secondary))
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
        return isRunning ? "Now, until \(end)" : "\(event.start.formatted(date: .omitted, time: .shortened)) – \(end)"
    }
}
