import IslandCore
import SwiftUI

/// The next event of the day, or a single line that offers to show it.
struct CalendarRows: View {
    var store: CalendarStore

    var body: some View {
        switch store.access {
        case .notAsked:
            HStack(spacing: 12) {
                RowSymbol(symbol: "calendar")
                Text("Show your next event")
                    .font(.islandTitle)
                Spacer(minLength: 0)
                TextButton(title: "Allow", action: store.requestAccess)
            }
        case .allowed:
            if let event = CalendarEvent.upcoming(in: store.events, at: .now) {
                HStack(spacing: 12) {
                    RowSymbol(symbol: "calendar")
                    VStack(alignment: .leading, spacing: 1) {
                        Text(event.title)
                            .font(.islandTitle)
                        Text(detail(for: event))
                            .font(.islandDetail)
                            .foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        case .denied:
            EmptyView()
        }
    }

    /// Lets the panel skip the section instead of leaving a gap.
    static func isEmpty(_ store: CalendarStore) -> Bool {
        switch store.access {
        case .notAsked: false
        case .allowed: CalendarEvent.upcoming(in: store.events, at: .now) == nil
        case .denied: true
        }
    }

    private func detail(for event: CalendarEvent) -> String {
        let time = event.start.formatted(date: .omitted, time: .shortened)
        let day = Calendar.current.isDateInToday(event.start) ? "" : "Tomorrow "
        return event.place.isEmpty ? day + time : "\(day)\(time) · \(event.place)"
    }
}
