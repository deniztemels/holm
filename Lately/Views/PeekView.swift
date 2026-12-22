import IslandCore
import SwiftUI

/// Shown on hover and for announcements: the single most important thing.
struct PeekView: View {
    var model: IslandModel

    var body: some View {
        Group {
            if model.showsLevel {
                VolumePeek(store: model.audio)
                    .transition(.blurReplace)
            } else if let activity = model.focus {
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
                    } else if activity.kind == .screenshotTaken, let url = model.shelf.list.screenshots.last {
                        ScreenshotPeek(url: url, preview: model.shelf.previews[url]) { model.open(.shelf) }
                    } else if activity.kind.isNotice {
                        NoticePeek(activity: activity)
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
        .animation(IslandMotion.contentIn, value: model.showsLevel)
        .contentShape(.rect)
        .onTapGesture { model.open() }
        .accessibilityAction(named: "Open", { model.open() })
    }
}

/// The volume while two fingers or the keys change it.
private struct VolumePeek: View {
    var store: AudioStore
    @State private var width = 1.0

    var body: some View {
        let volume = store.volume ?? 0
        HStack(spacing: 12) {
            RowSymbol(symbol: volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill", tint: .islandSound)
            Capsule()
                .fill(.controlFill(.hovered))
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.islandSound)
                        .frame(width: LevelGeometry(length: width, thickness: 8).fillLength(for: volume))
                }
                .frame(height: 8)
                .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
                // A key moves it by whole steps, which would jump.
                .animation(IslandMotion.reduceMotion ? nil : .snappy(duration: 0.18), value: volume)
            Text(volume, format: .percent.precision(.fractionLength(0)))
                .font(.islandTitle)
                .monospacedDigit()
                .frame(width: 46, alignment: .trailing)
                .padding(.trailing, 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Volume")
        .accessibilityValue(Text(volume, format: .percent.precision(.fractionLength(0))))
    }
}

/// A new screenshot, ready to be dragged into another app.
private struct ScreenshotPeek: View {
    var url: URL
    var preview: NSImage?
    var open: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            FilePicture(url: url, preview: preview, size: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text("Screenshot")
                    .font(.islandTitle)
                Text("On the shelf, ready to drag")
                    .font(.islandDetail)
                    .foregroundStyle(Color.islandSecondary)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .overlay { FileDragSource(url: url, preview: preview, onClick: open) }
        .accessibilityElement(children: .combine)
    }
}

/// Something was connected. Nothing to press, only to see.
private struct NoticePeek: View {
    var activity: Activity
    @State private var hasAppeared = false

    var body: some View {
        RowSymbol(symbol: activity.symbol ?? activity.kind.symbol, tint: activity.kind.tint)
            .symbolEffect(.bounce, options: .speed(0.8), value: hasAppeared)
            .onAppear { hasAppeared = !IslandMotion.reduceMotion }
        VStack(alignment: .leading, spacing: 1) {
            Text(activity.title)
                .font(.islandTitle)
            if !activity.detail.isEmpty {
                Text(activity.detail)
                    .font(.islandDetail)
                    .foregroundStyle(Color.islandSecondary)
            }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        if let badge = activity.badge {
            Text(badge)
                .font(.system(size: 26, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(activity.kind.tint)
                .padding(.trailing, 8)
        }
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
