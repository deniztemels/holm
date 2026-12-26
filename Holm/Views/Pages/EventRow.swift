import IslandCore
import SwiftUI

/// One event with its place, its time and the way into its call.
struct EventRow: View {
    var event: CalendarEvent
    var now: Date
    /// Set where the day is not clear from the place.
    var showsDay = false
    /// Set beside reminders, so all titles begin on one line.
    var markWidth: CGFloat?

    private var isRunning: Bool { !event.isAllDay && event.start <= now && now < event.end }

    var body: some View {
        HStack(spacing: 11) {
            Capsule()
                .fill(event.tint.opacity(isRunning ? 0.35 : 1))
                .overlay(alignment: .top) {
                    // Fills up while the event runs.
                    if isRunning {
                        Rectangle()
                            .fill(event.tint)
                            .scaleEffect(y: event.progress(at: now), anchor: .top)
                    }
                }
                .clipShape(.capsule)
                .frame(width: 5, height: 36)
                .frame(width: markWidth)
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
            if let link = event.meetingLink, event.canJoin(at: now) {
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

extension CalendarEvent {
    var tint: Color { color.map { Color($0) } ?? .islandCalendar }
}
