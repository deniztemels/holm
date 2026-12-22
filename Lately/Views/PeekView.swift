import IslandCore
import SwiftUI

/// Shown on hover and for announcements: the single most important thing.
struct PeekView: View {
    var model: IslandModel

    var body: some View {
        Group {
            if let activity = model.focus {
                HStack(spacing: 12) {
                    if activity.kind == .music {
                        // The cover itself travels above all states.
                        Color.clear
                            .frame(width: 40, height: 40)
                        ActivityText(activity: activity)
                        WaveformView(isPlaying: true, color: model.music.tint)
                            .frame(width: 24, height: 16)
                            .padding(.trailing, 10)
                    } else if activity.kind.isCountdown, let timer = model.timer.timer {
                        TimerPeek(store: model.timer, timer: timer, activity: activity)
                    } else {
                        ActivityRow(activity: activity, perform: model.perform)
                    }
                }
                .id(activity.id)
                .transition(.blurReplace)
            } else {
                HStack(spacing: 12) {
                    RowSymbol(symbol: "checkmark", tint: .islandBreak)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("All clear")
                            .font(.islandTitle)
                        Text("Click to open")
                            .font(.islandDetail)
                            .foregroundStyle(Color.islandSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
        // The same distance on all sides keeps the round symbol concentric with the end of the island.
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(.rect)
        .onTapGesture { model.open() }
        .accessibilityAction(named: "Open", { model.open() })
    }
}

private struct TimerPeek: View {
    var store: TimerStore
    var timer: CountdownTimer
    var activity: Activity

    var body: some View {
        TimerTicker(timer: timer) { remaining in
            HStack(spacing: 12) {
                TimerRingButton(timer: timer, remaining: remaining, color: store.color, size: 40, action: store.toggle)
                Text(store.pomodoro?.phase.name ?? "Timer")
                    .font(.islandTitle)
                    .lineLimit(1)
                Spacer(minLength: 0)
                RollingClock(remaining: remaining, size: 30)
                    .foregroundStyle(store.color)
                    .opacity(timer.isPaused ? 0.55 : 1)
                    .padding(.trailing, 8)
            }
        }
    }
}
