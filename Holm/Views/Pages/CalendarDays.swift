import IslandCore
import SwiftUI

/// Weekday and date as on the Calendar icon. It always shows today.
struct TodayButton: View {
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

/// One of the next days, with a dot for everything that is planned.
struct DayButton: View {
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
extension Date {
    func weekdayName(_ width: Date.FormatStyle.Symbol.Weekday) -> String {
        formatted(.dateTime.weekday(width).locale(Locale(identifier: "en_US")))
    }

    var spokenDay: String { formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "en_US"))) }
}

extension Int {
    var spokenEntries: String { self == 0 ? "" : self == 1 ? "1 entry" : "\(self) entries" }
}
