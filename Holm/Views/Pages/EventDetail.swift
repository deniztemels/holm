import IslandCore
import SwiftUI

/// An event of the plan. A click shows all of it.
struct EventButton: View {
    var event: CalendarEvent
    var now: Date
    var markWidth: CGFloat?
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            EventRow(event: event, now: now, markWidth: markWidth)
                .overlay(alignment: .trailing) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.islandSecondary)
                        .opacity(isHovered && !event.canJoin(at: now) ? 1 : 0)
                        .padding(.trailing, 4)
                        .accessibilityHidden(true)
                }
                .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .keyboardReachable(in: .rect(cornerRadius: 14), action: action)
        .accessibilityHint("Shows the details")
    }
}

/// Everything about one event, in the place of the plan.
struct EventDetail: View {
    var event: CalendarEvent
    var store: CalendarStore
    var now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                GlyphButton(title: "Back", symbol: "chevron.left", glyph: 14, size: 28) { store.leaveDetail() }
                    .fontWeight(.semibold)
                    .padding(.leading, -8)
                Text(event.title)
                    .font(.islandHeadline)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            VStack(alignment: .leading, spacing: 7) {
                line("clock", time)
                if !event.place.isEmpty { place }
                if !facts.isEmpty { line("circle.fill", facts, tint: event.tint, size: 9) }
            }
            if let notes = event.details.notes {
                Text(notes)
                    .font(.islandDetail)
                    .foregroundStyle(Color.islandSecondary)
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                TextButton(title: "Open in Calendar") { store.openInCalendar(event) }
                if let countdown {
                    let isCounting = store.isCounting(to: countdown)
                    if isCounting || store.countdowns.count < EventCountdown.limit {
                        TextButton(title: isCounting ? "Stop Counting" : "Count Days") { store.toggle(countdown) }
                    }
                }
                Spacer(minLength: 0)
                if let link = event.meetingLink {
                    TextButton(title: "Join", isMain: true, color: .islandBreak) { NSWorkspace.shared.open(link) }
                }
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// For an event of today there is nothing to count.
    private var countdown: EventCountdown? { EventCountdown.canCount(to: event, from: now, calendar: .current) ? EventCountdown(event) : nil }

    private var time: String {
        let isOneDay = Calendar.current.isDate(event.start, inSameDayAs: max(event.end - 1, event.start))
        if event.isAllDay { return isOneDay ? "All day" : "\(event.start.shortDay) – \((event.end - 1).shortDay)" }
        let start = event.start.formatted(date: .omitted, time: .shortened), end = event.end.formatted(date: .omitted, time: .shortened)
        guard isOneDay else { return "\(event.start.shortDay), \(start) – \(event.end.shortDay), \(end)" }
        let length = Duration.seconds(event.end.timeIntervalSince(event.start)).formatted(.units(allowed: [.hours, .minutes], width: .narrow).locale(Locale(identifier: "en_US")))
        return "\(start) – \(end), \(length)"
    }

    /// Small things that share one line.
    private var facts: String {
        let people = event.details.people
        return [event.details.calendar, event.details.repeats ? "repeats" : nil, people > 1 ? "\(people) people" : nil].compactMap(\.self).joined(separator: " · ")
    }

    private var place: some View {
        Button {
            guard let query = event.place.addingPercentEncoding(withAllowedCharacters: .alphanumerics), let url = URL(string: "maps://?q=\(query)") else { return }
            NSWorkspace.shared.open(url)
        } label: { line("mappin.and.ellipse", event.place) }
            .buttonStyle(PressableButtonStyle())
            .help("Show in Maps")
            .accessibilityHint("Shows it in Maps")
    }

    private func line(_ symbol: String, _ text: String, tint: Color = .islandSecondary, size: Double = 12) -> some View {
        HStack(spacing: 9) {
            Image(systemName: symbol)
                .symbolRenderingMode(.monochrome)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 18)
                .accessibilityHidden(true)
            Text(text)
                .font(.islandBody)
                .monospacedDigit()
                .lineLimit(1)
        }
        .contentShape(.rect)
    }
}

private extension Date {
    var shortDay: String { formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "en_US"))) }
}
