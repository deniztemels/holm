import IslandCore
import SwiftUI

/// Shown on hover and for announcements: the single most important thing.
struct PeekView: View {
    var model: IslandModel

    var body: some View {
        Group {
            if let level = model.shownLevel {
                LevelPeek(kind: level, level: (level == .volume ? model.audio.volume : model.brightness.level) ?? 0)
                    .id(level)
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
                        ScreenshotPeek(url: url, store: model.shelf) { model.open(.shelf) }
                    } else if case .addToShelf(let url) = activity.action {
                        DownloadPeek(activity: activity, url: url, model: model)
                    } else if activity.kind.isNotice || activity.kind == .downloading {
                        NoticePeek(activity: activity, perform: model.perform)
                    } else {
                        ActivityRow(activity: activity, perform: model.perform)
                    }
                }
                .id(activity.id)
                .transition(.blurReplace)
            } else {
                HStack(spacing: 12) {
                    RowSymbol(symbol: "checkmark", tint: .islandBreak)
                    TextPair(title: "All clear", detail: "Click to open")
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
        // The same distance on all sides keeps the round symbol concentric with the end of the island.
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(IslandMotion.contentIn, value: model.shownLevel)
        // The battery of headphones arrives a moment after them.
        .animation(IslandMotion.contentIn, value: model.announced?.badge)
        .contentShape(.rect)
        .onTapGesture { model.open() }
        .accessibilityAction(named: "Open", { model.open() })
    }
}

/// The volume or the brightness while two fingers or the keys change it.
private struct LevelPeek: View {
    var kind: IslandModel.Level
    var level: Double
    @State private var width = 1.0

    var body: some View {
        HStack(spacing: 12) {
            RowSymbol(symbol: symbol, tint: .islandSound, level: kind == .volume ? level : nil)
                .contentTransition(.symbolEffect(.replace))
                .animation(IslandMotion.control, value: symbol)
            Capsule()
                .fill(.controlFill(.hovered))
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.islandSound)
                        .frame(width: LevelGeometry(length: width, thickness: 8).fillLength(for: level))
                }
                .frame(height: 8)
                .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
                // A key moves it by whole steps, which would jump.
                .animation(IslandMotion.reduceMotion ? nil : .snappy(duration: 0.18), value: level)
            Text(level, format: .percent.precision(.fractionLength(0)))
                .font(.islandTitle)
                .monospacedDigit()
                .frame(width: 46, alignment: .trailing)
                .padding(.trailing, 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind == .volume ? "Volume" : "Brightness")
        .accessibilityValue(Text(level, format: .percent.precision(.fractionLength(0))))
    }

    private var symbol: String {
        switch kind {
        case .volume: level == 0 ? "speaker.slash.fill" : "speaker.wave.3.fill"
        case .brightness: level < 0.5 ? "sun.min.fill" : "sun.max.fill"
        }
    }
}

/// A new screenshot, ready to be dragged into another app.
private struct ScreenshotPeek: View {
    var url: URL
    var store: ShelfStore
    var open: () -> Void

    var body: some View {
        let preview = store.previews[url], note = store.note?.file == url ? store.note : nil
        HStack(spacing: 12) {
            FilePicture(url: url, preview: preview, size: 40)
            TextPair(title: "Screenshot", detail: note?.text ?? "On the shelf, ready to drag")
                .lineLimit(1)
                .contentTransition(.opacity)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .overlay { ShelfDragSource(item: .file(url), preview: preview, onClick: open) }
        .accessibilityElement(children: .combine)
        CircleButton(title: "Copy Text", symbol: note?.isDone == true ? "checkmark" : "text.viewfinder", size: 36) { store.copyText(in: url) }
            .animation(IslandMotion.control, value: note)
    }
}

/// A finished download, ready to be dragged into another app. A click shows it in the Finder.
private struct DownloadPeek: View {
    var activity: Activity
    var url: URL
    var model: IslandModel

    var body: some View {
        HStack(spacing: 12) {
            FilePicture(url: url, preview: nil, size: 40)
            TextPair(title: activity.title, detail: activity.detail)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .overlay {
            ShelfDragSource(item: .file(url), preview: nil) {
                model.shelf.showInFinder(url)
                model.close()
            }
        }
        .accessibilityElement(children: .combine)
        ActionButton(action: .addToShelf(url), color: activity.tint, perform: model.perform)
    }
}

/// Something was connected or is on its way. Mostly nothing to press, only to see.
private struct NoticePeek: View {
    var activity: Activity
    var perform: (Activity.Action) -> Void
    @State private var hasAppeared = false

    var body: some View {
        RowSymbol(symbol: activity.symbol ?? activity.kind.symbol, tint: activity.kind.tint)
            .symbolEffect(.bounce, options: .speed(0.8), value: hasAppeared)
            .onAppear { hasAppeared = !IslandMotion.reduceMotion }
        TextPair(title: activity.title, detail: activity.detail)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        if let badge = activity.badge {
            Text(badge)
                .font(.system(size: 26, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(activity.progress.map(Color.battery) ?? activity.kind.tint)
                .padding(.trailing, 8)
                .transition(.blurReplace)
        }
        if let action = activity.action {
            ActionButton(action: action, color: activity.kind.tint, perform: perform)
                .transition(.blurReplace)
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
