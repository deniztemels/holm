import IslandCore
import SwiftUI

/// A ruler to choose the minutes from, or the rounds of a pomodoro.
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
    }

    private var minutes: some View {
        TimeRuler(minutes: Bindable(store).customMinutes) { minutes in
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
