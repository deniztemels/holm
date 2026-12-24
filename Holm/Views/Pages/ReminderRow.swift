import IslandCore
import SwiftUI

/// Laid out like an event, with a circle to tick off instead of the bar.
struct ReminderRow: View {
    static let markWidth = 20.0

    var reminder: Reminder
    var now: Date
    var isDone: Bool
    var toggle: () -> Void
    @State private var isHovered = false

    private var isOverdue: Bool { reminder.isOverdue(at: now, calendar: .current) }

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 11) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: 20, weight: isDone ? .regular : .light))
                    .foregroundStyle(isDone || isHovered ? reminder.tint : reminder.tint.opacity(0.8))
                    .contentTransition(IslandMotion.reduceMotion ? .identity : .symbolEffect(.replace))
                    .frame(width: Self.markWidth, height: 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text(reminder.title)
                        .font(.islandTitle)
                        .strikethrough(isDone)
                    if let time {
                        Text(time)
                            .font(.islandDetail)
                            .foregroundStyle(isOverdue && !isDone ? .red : .islandSecondary)
                    }
                }
                .lineLimit(1)
                Spacer(minLength: 0)
            }
            .opacity(isDone ? 0.55 : 1)
            .frame(minHeight: 40)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .animation(IslandMotion.control, value: isDone)
        .tracksHover($isHovered)
        .keyboardReachable(in: .rect(cornerRadius: 14), action: toggle)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isDone ? .isSelected : [])
        .accessibilityHint(isDone ? "Marks it as open" : "Marks it as done")
    }

    /// Nothing for a reminder that only names this day.
    private var time: String? {
        let clock = reminder.hasTime ? reminder.due.formatted(date: .omitted, time: .shortened) : nil
        guard isOverdue, !Calendar.current.isDate(reminder.due, inSameDayAs: now) else { return clock }
        if Calendar.current.isDate(reminder.due, inSameDayAs: now - 24 * 3600) { return clock.map { "Yesterday, \($0)" } ?? "Yesterday" }
        return reminder.due.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "en_US")))
    }
}

/// One line that offers the reminders. Whoever said no is not asked again.
struct ReminderAccess: View {
    var store: ReminderStore

    var body: some View {
        HStack(spacing: 12) {
            RowSymbol(symbol: "list.bullet", tint: .islandCalendar)
            Text("Show your reminders here")
                .font(.islandTitle)
            Spacer(minLength: 0)
            TextButton(title: "Allow", action: store.requestAccess)
        }
    }
}

extension Reminder {
    var tint: Color { color.map { Color($0) } ?? .islandCalendar }
}
