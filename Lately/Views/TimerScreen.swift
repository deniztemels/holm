import IslandCore
import SwiftUI

struct TimerScreen: View {
    var store: TimerStore
    /// Told where the ring belongs. The ring itself travels above all states.
    var ringMoved: ((Double) -> Void)?

    var body: some View {
        ZStack {
            if let timer = store.timer {
                TimerTicker(timer: timer) { remaining in
                    ZStack {
                        if remaining > 0 {
                            RunningTimer(store: store, timer: timer, remaining: remaining, ringMoved: ringMoved)
                                .transition(.blurReplace)
                        } else {
                            FinishedTimer(store: store)
                                .transition(.blurReplace)
                        }
                    }
                    .animation(IslandMotion.contentIn, value: remaining > 0)
                }
                .transition(.blurReplace)
            } else {
                NewTimer(store: store)
                    .transition(.blurReplace)
            }
        }
        .animation(IslandMotion.contentIn, value: store.timer == nil)
        .animation(IslandMotion.contentIn, value: store.pomodoro)
    }
}

extension CountdownTimer {
    var end: Date? {
        if case .running(let end) = state { end } else { nil }
    }
}

/// Buttons on the left and the time large on the right, like the timer of an iPhone.
private struct RunningTimer: View {
    var store: TimerStore
    var timer: CountdownTimer
    var remaining: TimeInterval
    var ringMoved: ((Double) -> Void)?

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                TimerRingButton(timer: timer, remaining: remaining, color: store.color, size: 72, drawsRing: ringMoved == nil, action: store.toggle)
                    .onGeometryChange(for: Double.self) { $0.frame(in: .named(OpenView.space)).minY } action: { top in
                        Task { ringMoved?(top) }
                    }
                CircleButton(title: "End", symbol: "xmark", size: 48, action: store.stop)
                if let pomodoro = store.pomodoro {
                    CircleButton(title: "Skip to \(pomodoro.next.name.lowercased())", symbol: "forward.end.fill", size: 48, action: store.startNextPhase)
                } else {
                    CircleButton(title: "Add 5 minutes", symbol: "goforward.5", size: 48, action: store.extend)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: -4) {
                    Text(label)
                        .font(.islandBody)
                        .lineLimit(1)
                    RollingClock(remaining: remaining, size: 50)
                        .opacity(timer.isPaused ? 0.55 : 1)
                        .animation(IslandMotion.control, value: timer.isPaused)
                }
                .foregroundStyle(store.color)
                .accessibilityElement(children: .combine)
            }
            if let pomodoro = store.pomodoro {
                PomodoroTrack(plan: pomodoro.plan, step: pomodoro.step, progress: 1 - remaining / max(timer.duration, 1))
            }
        }
    }

    private var label: String {
        if timer.isPaused { return "Paused" }
        guard let pomodoro = store.pomodoro else { return "Timer" }
        return pomodoro.phase.isBreak ? pomodoro.phase.name : "Focus \(pomodoro.round) of \(Pomodoro.rounds)"
    }
}

private struct FinishedTimer: View {
    var store: TimerStore

    var body: some View {
        HStack(spacing: 14) {
            RowSymbol(symbol: "bell.fill", tint: store.color, size: 64, isCalling: true)
            Text(store.pomodoro.map { $0.phase.isBreak ? "Break is over" : "Round \($0.round) done" } ?? "Time is up")
                .font(.islandHeadline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            CircleButton(title: "End", symbol: "xmark", action: store.stop)
            if let pomodoro = store.pomodoro {
                TextButton(title: pomodoro.next.name, isMain: true, color: pomodoro.next.color, action: store.startNextPhase)
            } else {
                TextButton(title: "+5 min", isMain: true, color: store.color, action: store.extend)
            }
        }
        .frame(minHeight: 72)
    }
}

private struct NewTimer: View {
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
        HStack(spacing: 20) {
            DialView(minutes: Bindable(store).customMinutes, color: .islandTimer, size: 136)
            VStack(spacing: 8) {
                LazyVGrid(columns: [GridItem(spacing: 8), GridItem()], spacing: 8) {
                    ForEach(TimerStore.presets, id: \.self) { minutes in
                        PresetButton(minutes: minutes) { store.start(minutes: minutes) }
                    }
                }
                TextButton(title: "Start", isMain: true, color: .islandTimer, isWide: true) { store.start(minutes: store.customMinutes) }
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
                Text("\(Pomodoro.rounds) rounds, then \(plan.longBreak) min off")
                    .font(.islandDetail)
                    .contentTransition(.numericText())
                Spacer()
                TextButton(title: "Start", isMain: true, color: .islandTimer) { store.start(plan) }
            }
        }
    }
}

/// Starts at once, which its symbol says.
private struct PresetButton: View {
    var minutes: Int
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: "play.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(Color.islandTimer)
                Text("\(minutes) min")
                    .font(.islandBody)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(.white.opacity(isHovered ? 0.2 : 0.1), in: .rect(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
        .keyboardReachable(in: .rect(cornerRadius: 14), action: action)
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
            .background(.white.opacity(isHovered ? 0.16 : 0.08), in: .rect(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.islandTimer, lineWidth: 2)
                    .opacity(isSelected ? 1 : 0)
            }
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
        .keyboardReachable(in: .rect(cornerRadius: 16), action: action)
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
