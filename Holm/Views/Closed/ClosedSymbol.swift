import IslandCore
import SwiftUI

struct ClosedSymbol: View {
    var activity: Activity

    var body: some View {
        if activity.kind == .music {
            // The cover itself travels above all states.
            Color.clear
                .frame(width: 20, height: 20)
        } else if activity.kind.isCountdown, let start = activity.start, let deadline = activity.deadline {
            TimerRing(start: start, deadline: deadline, color: activity.tint)
                .frame(width: 15, height: 15)
                .frame(width: 20, height: 20)
        } else if activity.kind == .batteryCritical, let level = activity.progress {
            BatteryGlyph(level: level, color: activity.tint, width: 19)
                .frame(width: 20, height: 20)
        } else if let progress = activity.progress {
            // A paused timer is the running one standing still.
            RingArc(left: progress, color: activity.tint)
                .frame(width: 15, height: 15)
                .overlay {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 6, weight: .black))
                        .foregroundStyle(activity.tint)
                }
                .frame(width: 20, height: 20)
        } else if activity.kind == .timerFinished {
            let isBreak = activity.action == .startBreak
            Group {
                if isBreak { SteamingCup(size: 13, color: activity.tint, times: 3) } else { RingingBell(size: 13, color: activity.tint, times: 4) }
            }
            .frame(width: 20, height: 20)
        } else {
            Image(systemName: activity.symbol ?? activity.kind.symbol)
                .font(.islandBody)
                .foregroundStyle(activity.tint)
                .frame(width: 20, height: 20)
        }
    }
}

/// Moves in steps that are too small to see, so it needs no animation.
struct TimerRing: View {
    var start: Date
    var deadline: Date
    var color: Color

    var body: some View {
        TimelineView(CountdownSchedule(deadline: deadline, step: 5)) { context in
            let total = max(deadline.timeIntervalSince(start), 1)
            let left = (deadline.timeIntervalSince(context.date) / total).clamped(to: 0...1)
            RingArc(left: left, color: color)
        }
        .accessibilityHidden(true)
    }
}

private struct RingArc: View {
    var left: Double
    var color: Color

    var body: some View {
        Circle()
            .stroke(color.opacity(0.3), lineWidth: 2.5)
            .overlay {
                Circle()
                    .trim(from: 0, to: left)
                    .stroke(color, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
    }
}
