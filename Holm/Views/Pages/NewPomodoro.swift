import IslandCore
import SwiftUI

/// The four numbers of a pomodoro. The ruler below them changes the one that is chosen.
struct NewPomodoro: View {
    var store: TimerStore
    @State private var part = Pomodoro.Plan.Part.focus
    @Namespace private var selection

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 0) {
                ForEach(Pomodoro.Plan.Part.allCases, id: \.self) { part in
                    PartButton(part: part, value: store.plan[part], isSelected: part == self.part, selection: selection) { self.part = part }
                }
            }
            ZStack {
                // The three lengths share a ruler, which glides from one to the other.
                if part == .rounds { ruler(spacing: 42).transition(.blurReplace) } else { ruler(spacing: 11.5).transition(.blurReplace) }
            }
            PomodoroTrack(plan: store.plan)
            HStack {
                SoftButton(title: "Start Pomodoro", color: .islandTimer, action: store.startPomodoro)
                Spacer(minLength: 8)
                TimelineView(.everyMinute) { context in EndOfWork(end: context.date + Double(store.plan.minutesOfWork) * 60) }
            }
        }
        .animation(IslandMotion.control, value: part)
        .animation(IslandMotion.control, value: store.plan)
    }

    private func ruler(spacing: Double) -> some View {
        TimeRuler(part.name, minutes: Bindable(store).plan[part], in: part.range, spacing: spacing, color: part.color)
    }
}

private struct PartButton: View {
    var part: Pomodoro.Plan.Part
    var value: Int
    var isSelected: Bool
    var selection: Namespace.ID
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: -1) {
                Text("\(value)")
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(part.color)
                    .contentTransition(.numericText(value: Double(value)))
                Text(part.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(isSelected ? .white : Color.islandSecondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(part.color.opacity(0.2))
                        .matchedGeometryEffect(id: "selection", in: selection)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .keyboardReachable(in: .rect(cornerRadius: 20), action: action)
        .accessibilityLabel("\(part.name), \(value)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// When the last focus would be over. Tells more than a sum of minutes.
private struct EndOfWork: View {
    var end: Date

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("until")
                .font(.islandBody)
                .opacity(0.7)
            Text(end, format: .dateTime.hour().minute())
                .font(.system(size: 34, weight: .light))
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .foregroundStyle(Color.islandTimer)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }
}

private extension Pomodoro.Plan.Part {
    var name: String {
        switch self {
        case .focus: "Focus"
        case .shortBreak: "Break"
        case .longBreak: "Long break"
        case .rounds: "Rounds"
        }
    }

    var color: Color {
        switch self {
        case .focus: .islandTimer
        case .shortBreak, .longBreak: .islandBreak
        case .rounds: .white
        }
    }
}
