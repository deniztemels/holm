import IslandCore
import SwiftUI

/// A ruler to choose the minutes from, the rounds of a pomodoro, or the stopwatch.
struct NewTimer: View {
    var store: TimerStore
    var stopwatch: StopwatchStore
    var apps: AppWatch
    var preferences: Preferences
    @Namespace private var selection

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 2) {
                ForEach(TimerStore.Mode.allCases, id: \.self) { mode in
                    ChoiceButton(title: mode.rawValue, isSelected: store.mode == mode, color: mode.color, selection: selection) { store.mode = mode }
                }
            }
            switch store.mode {
            case .timer: minutes.transition(.blurReplace)
            case .pomodoro: NewPomodoro(store: store).transition(.blurReplace)
            case .stay: NewStay(store: store, apps: apps, preferences: preferences).transition(.blurReplace)
            case .stopwatch: StopwatchView(store: stopwatch).transition(.blurReplace)
            }
        }
        .animation(IslandMotion.page, value: store.mode)
    }

    private var minutes: some View {
        TimeRuler(minutes: Bindable(store).customMinutes, in: CountdownTimer.allowedMinutes) { minutes in
            HStack {
                SoftButton(title: "Start Timer", color: .islandTimer) { store.start(minutes: store.customMinutes) }
                Spacer(minLength: 8)
                Text(RemainingTime.clock(Double(minutes) * 60))
                    .font(.system(size: 48, weight: .light))
                    .monospacedDigit()
                    .kerning(-0.5)
                    .foregroundStyle(Color.islandTimer)
                    .lineLimit(1)
                    .frame(height: 46)
                    .accessibilityHidden(true)
            }
            .padding(.top, 6)
        }
    }
}

private extension TimerStore.Mode {
    var color: Color { self == .stay ? .islandStay : .islandTimer }
}
