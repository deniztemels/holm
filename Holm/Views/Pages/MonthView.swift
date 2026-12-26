import IslandCore
import SwiftUI

/// The whole month beside the large date. Nothing lies behind it.
struct MonthView: View {
    private static let letters = MonthGrid.columns(["S", "M", "T", "W", "T", "F", "S"], calendar: .current)

    var month: MonthGrid
    var chosenDay: Date
    var colors: (Date) -> [Color]
    var choose: (Date) -> Void
    var move: (Int) -> Void
    /// Two fingers have come this far since the last month.
    @State private var scrolled = 0.0
    @State private var lastTurn = Date.distantPast
    @State private var isLater = true

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                Text(month.start.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "en_US"))))
                    .font(.islandTitle)
                    .contentTransition(.numericText())
                    .padding(.leading, 11)
                Spacer(minLength: 0)
                GlyphButton(title: "Previous Month", symbol: "chevron.left", glyph: 13, size: 26) { turn(-1) }
                GlyphButton(title: "Next Month", symbol: "chevron.right", glyph: 13, size: 26) { turn(1) }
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
            .transition(slide)
            .overlay { ScrollWheelReader(followsContent: true, onScroll: scroll) }
        }
        // The month that comes or goes ends here, but the focus ring of a day at the edge does not.
        .clipShape(Rectangle().inset(by: -5))
    }

    /// Later months come from below, like in the calendar of an iPhone.
    private var slide: AnyTransition {
        guard !IslandMotion.reduceMotion else { return .opacity }
        let distance = isLater ? 26.0 : -26
        return .asymmetric(insertion: .offset(y: distance).combined(with: .opacity), removal: .offset(y: -distance).combined(with: .opacity))
    }

    private func turn(_ months: Int) {
        isLater = months > 0
        // The month that leaves has to know the way as well, and it only learns it by being drawn once more.
        Task { move(months) }
    }

    /// One month at a time, however far the fingers go.
    private func scroll(by points: Double) {
        guard Date.now.timeIntervalSince(lastTurn) > 0.35 else { return scrolled = 0 }
        scrolled += points
        guard abs(scrolled) > 40 else { return }
        lastTurn = .now
        Haptics.turn()
        turn(scrolled < 0 ? 1 : -1)
        scrolled = 0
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
