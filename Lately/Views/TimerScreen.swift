import IslandCore
import SwiftUI

struct TimerScreen: View {
    @Bindable var store: TimerStore

    var body: some View {
        if let timer = store.timer {
            VStack(spacing: 16) {
                TimerClock(timer: timer)
                HStack(spacing: 8) {
                    TimelineView(CountdownSchedule(deadline: timer.end ?? .distantPast, step: 60)) { context in
                        if timer.isPaused {
                            TextButton(title: "Resume", isMain: true, action: store.resume)
                        } else if !timer.isFinished(at: context.date) {
                            TextButton(title: "Pause", isMain: true, action: store.pause)
                        }
                    }
                    TextButton(title: "+5 min", action: store.extend)
                    TextButton(title: "End", action: store.stop)
                }
            }
            .frame(maxWidth: .infinity)
        } else {
            VStack(spacing: 16) {
                HStack(spacing: 8) {
                    ForEach(TimerStore.presets, id: \.self) { minutes in
                        TimerPreset(minutes: minutes) { store.start(minutes: minutes) }
                    }
                }
                HStack(spacing: 8) {
                    CircleButton(title: "Less", symbol: "minus", size: 34) { store.customMinutes -= 5 }
                    Text("\(store.customMinutes) min")
                        .font(.islandTitle)
                        .monospacedDigit()
                        .frame(minWidth: 56)
                    CircleButton(title: "More", symbol: "plus", size: 34) { store.customMinutes += 5 }
                    Spacer()
                    TextButton(title: "Start", isMain: true) { store.start(minutes: store.customMinutes) }
                }
            }
        }
    }
}

extension CountdownTimer {
    var end: Date? {
        if case .running(let end) = state { end } else { nil }
    }
}

private struct TimerPreset: View {
    var minutes: Int
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Text("\(minutes)")
                    .font(.system(size: 24, weight: .semibold))
                    .monospacedDigit()
                Text("min")
                    .font(.islandDetail)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 72)
            .background(.controlFill(isHovered ? .hovered : .control), in: .rect(cornerRadius: 22))
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
        .keyboardReachable(in: .rect(cornerRadius: 24), action: action)
        .accessibilityLabel("Start \(minutes) minutes")
    }
}

/// Seconds are only drawn here, while the panel is open.
private struct TimerClock: View {
    var timer: CountdownTimer

    var body: some View {
        if let end = timer.end {
            TimelineView(CountdownSchedule(deadline: end, step: 1)) { context in
                label(for: timer.remaining(at: context.date))
            }
        } else {
            label(for: timer.remaining(at: .now))
                .opacity(0.6)
        }
    }

    private func label(for remaining: TimeInterval) -> some View {
        VStack(spacing: 8) {
            Text(remaining > 0 ? RemainingTime.clock(remaining) : "Time is up")
                .font(.system(size: 44, weight: .medium))
                .monospacedDigit()
            Capsule()
                .fill(.controlFill(.control))
                .frame(height: 4)
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(.controlFill(.strong))
                        .scaleEffect(x: min(remaining / max(timer.duration, 1), 1), anchor: .leading)
                }
                .clipShape(.capsule)
                .accessibilityHidden(true)
        }
    }
}
