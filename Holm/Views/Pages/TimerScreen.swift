import IslandCore
import SwiftUI

struct TimerScreen: View {
    var store: TimerStore
    var stopwatch: StopwatchStore
    var apps: AppWatch
    var preferences: Preferences

    var body: some View {
        VStack(spacing: 16) {
            if store.timer != nil {
                TimerSection(store: store)
                    .transition(.blurReplace)
                if stopwatch.watch != nil {
                    StopwatchView(store: stopwatch)
                        .transition(.blurReplace)
                }
            } else {
                NewTimer(store: store, stopwatch: stopwatch, apps: apps, preferences: preferences)
                    .transition(.blurReplace)
            }
        }
        .animation(IslandMotion.contentIn, value: store.timer == nil)
        .animation(IslandMotion.contentIn, value: stopwatch.watch == nil)
    }
}

/// The timer that runs or has just ended. Also stands on the Now page.
struct TimerSection: View {
    var store: TimerStore

    var body: some View {
        if let timer = store.timer {
            TimerTicker(timer: timer) { remaining in
                ZStack {
                    if remaining > 0 {
                        RunningTimer(store: store, timer: timer, remaining: remaining)
                            .transition(.blurReplace)
                    } else {
                        FinishedTimer(store: store)
                            .transition(.blurReplace)
                    }
                }
                .animation(IslandMotion.contentIn, value: remaining > 0)
            }
            .animation(IslandMotion.contentIn, value: store.pomodoro)
            .animation(IslandMotion.contentIn, value: store.stay == nil)
        }
    }
}

/// Buttons on the left and the time large on the right, like the timer of an iPhone.
private struct RunningTimer: View {
    var store: TimerStore
    var timer: CountdownTimer
    var remaining: TimeInterval

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                RingButton(timer: timer, remaining: remaining, color: store.color, size: 72, action: store.toggle)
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
                        .opacity(timer.isPaused ? 0.72 : 1)
                        .animation(IslandMotion.control, value: timer.isPaused)
                }
                .foregroundStyle(store.color)
                .accessibilityElement(children: .combine)
            }
            if let stay = store.stay {
                StayLeaving(title: names(of: stay), detail: when, leave: store.leaveStay)
                    .transition(.blurReplace)
            }
            if let pomodoro = store.pomodoro {
                PomodoroTrack(plan: pomodoro.plan, step: pomodoro.step, progress: 1 - remaining / max(timer.duration, 1), color: store.stay == nil ? .islandTimer : .islandStay)
            }
        }
    }

    /// There is room for about three.
    private func names(of stay: Stay) -> String {
        let names = stay.apps.map(\.name)
        return names.count > 3 ? "\(names.prefix(2).joined(separator: ", ")) +\(names.count - 2)" : names.joined(separator: ", ")
    }

    /// When the other apps are free.
    private var when: String {
        if store.pomodoro?.phase.isBreak == true { return "Again after the break" }
        if timer.isPaused { return "Free while paused" }
        return store.pomodoro == nil ? "Until the time is up" : "Until the break"
    }

    private var label: String {
        if timer.isPaused { return "Paused" }
        guard let pomodoro = store.pomodoro else { return "Timer" }
        return pomodoro.phase.isBreak ? pomodoro.phase.name : "Focus \(pomodoro.round) of \(pomodoro.plan.rounds)"
    }
}

private struct FinishedTimer: View {
    var store: TimerStore

    var body: some View {
        HStack(spacing: 14) {
            let isBreakNext = store.pomodoro?.next.isBreak == true
            RowSymbol(symbol: isBreakNext ? "cup.and.saucer.fill" : "bell.fill", tint: isBreakNext ? .islandBreak : store.color, size: 64, isCalling: true)
            Text(store.pomodoro.map { $0.phase.isBreak ? "Break is over" : "Round \($0.round) done" } ?? "Time is up")
                .font(.islandHeadline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            CircleButton(title: "End", symbol: "xmark", action: store.stop)
            if let pomodoro = store.pomodoro {
                TextButton(title: pomodoro.next.name, isMain: true, color: pomodoro.next.color, action: store.startOfferedPhase)
            } else {
                TextButton(title: "+5 min", isMain: true, color: store.color, action: store.extend)
            }
        }
        .frame(minHeight: 72)
    }
}
