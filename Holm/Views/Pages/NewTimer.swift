import IslandCore
import SwiftUI

/// Minutes to choose from, or the rounds of a pomodoro.
struct NewTimer: View {
    private enum Mode: String, CaseIterable { case timer = "Timer", pomodoro = "Pomodoro" }

    var store: TimerStore
    @State private var mode = Mode.timer
    @State private var plan = Pomodoro.Plan.classic
    @Namespace private var selection

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 2) {
                ForEach(Mode.allCases, id: \.self) { mode in
                    Button { self.mode = mode } label: {
                        Text(mode.rawValue)
                            .font(.islandBody)
                            .foregroundStyle(self.mode == mode ? Color.islandTimer : .secondary)
                            .padding(.horizontal, 14)
                            .frame(height: 30)
                            .background {
                                if self.mode == mode {
                                    Capsule()
                                        .fill(Color.islandTimer.opacity(0.22))
                                        .matchedGeometryEffect(id: "selection", in: selection)
                                }
                            }
                    }
                    .buttonStyle(PressableButtonStyle())
                    .keyboardReachable(in: .capsule) { self.mode = mode }
                    .accessibilityAddTraits(self.mode == mode ? .isSelected : [])
                }
            }
            switch mode {
            case .timer: minutes.transition(.blurReplace)
            case .pomodoro: rounds.transition(.blurReplace)
            }
        }
        .animation(IslandMotion.page, value: mode)
        .animation(IslandMotion.control, value: plan)
        .animation(IslandMotion.control, value: store.customMinutes)
    }

    private var minutes: some View {
        VStack(spacing: 16) {
            HStack(spacing: 0) {
                ForEach(TimerStore.presets, id: \.self) { minutes in
                    if minutes != TimerStore.presets.first { Spacer(minLength: 0) }
                    MinutesButton(minutes: minutes) { store.start(minutes: minutes) }
                }
            }
            .padding(.horizontal, 10)
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    CircleButton(title: "Less", symbol: "minus", size: 34) { store.customMinutes -= 5 }
                    Text("\(store.customMinutes) min")
                        .font(.islandTitle)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(store.customMinutes)))
                        .frame(minWidth: 60)
                    CircleButton(title: "More", symbol: "plus", size: 34) { store.customMinutes += 5 }
                }
                .smoked(in: .capsule)
                Spacer()
                TextButton(title: "Start", isMain: true, color: .islandTimer) { store.start(minutes: store.customMinutes) }
            }
        }
    }

    private var rounds: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                ForEach(Pomodoro.Plan.all, id: \.self) { plan in
                    PlanButton(plan: plan, isSelected: plan == self.plan) { self.plan = plan }
                }
            }
            PomodoroTrack(plan: plan)
            HStack {
                Hint(text: "\(Pomodoro.rounds) rounds, then \(plan.longBreak) min off")
                    .contentTransition(.numericText())
                Spacer()
                TextButton(title: "Start", isMain: true, color: .islandTimer) { store.start(plan) }
            }
        }
    }
}

private struct MinutesButton: View {
    var minutes: Int
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: -2) {
                Text("\(minutes)")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                Text("min")
                    .font(.system(size: 11, weight: .semibold))
                    .opacity(0.75)
            }
            .foregroundStyle(Color.islandTimer)
            .frame(width: 72, height: 72)
            .background(Color.islandTimer.opacity(isHovered ? 0.32 : 0.18), in: .circle)
            .overlay {
                // An hour is the whole circle.
                ProgressRing(value: Double(minutes) / 60, color: .islandTimer, lineWidth: 3)
            }
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .keyboardReachable(in: .circle, action: action)
        .accessibilityLabel("Start \(minutes) minutes")
    }
}

private struct PlanButton: View {
    var plan: Pomodoro.Plan
    var isSelected: Bool
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                part(plan.focus, "focus", .islandTimer)
                part(plan.shortBreak, "break", .islandBreak)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 68)
            .background(.controlFill(isHovered ? .hovered : .control), in: .rect(cornerRadius: 22))
            .overlay {
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(Color.islandTimer, lineWidth: 2)
                    .opacity(isSelected ? 1 : 0)
            }
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .keyboardReachable(in: .rect(cornerRadius: 24), action: action)
        .accessibilityLabel("\(plan.focus) minutes focus, \(plan.shortBreak) minutes break")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func part(_ minutes: Int, _ name: String, _ color: Color) -> some View {
        VStack(spacing: -1) {
            Text("\(minutes)")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundStyle(color)
            Text(name)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.islandSecondary)
        }
    }
}
