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
        .tracksHover($isHovered)
        .keyboardReachable(in: .rect(cornerRadius: 14), action: action)
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "en_US"))))
        .accessibilityValue(events.isEmpty ? "" : "\(events.count) events")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
