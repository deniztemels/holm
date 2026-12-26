import IslandCore
import SwiftUI

/// Counts up, in the same places as the running timer. The laps lie below it.
struct StopwatchView: View {
    private static let lapHeight = 30.0
    private static let visibleLaps = 4

    var store: StopwatchStore
    var showsLaps = true

    var body: some View {
        let watch = store.watch, isPaused = watch?.isPaused ?? true
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                // The ring only creeps, so it needs far fewer steps than the digits.
                Ticker(watch: watch, step: 0.2) { elapsed in
                    RingButton(
                        isPaused: isPaused, title: watch == nil ? "Start" : isPaused ? "Resume" : "Pause",
                        value: elapsed.truncatingRemainder(dividingBy: 60) / 60, jump: 0, color: .islandTimer, size: 72, action: store.toggle
                    )
                }
                if let watch {
                    ZStack {
                        if watch.isPaused {
                            CircleButton(title: "Reset", symbol: "xmark", size: 48, action: store.reset).transition(.blurReplace)
                        } else {
                            CircleButton(title: "Lap", symbol: "flag.fill", size: 48) {
                                Haptics.step()
                                store.endLap()
                            }
                            .transition(.blurReplace)
                        }
                    }
                    .transition(.blurReplace)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: -4) {
                    Text(label(for: watch))
                        .font(.islandBody)
                        .contentTransition(.opacity)
                    // Hundredths are what makes it a stopwatch, but nobody can read them faster than this.
                    Ticker(watch: watch, step: 1.0 / 15) { elapsed in
                        Text(Self.text(elapsed))
                            .font(.system(size: 46, weight: .light))
                            .monospacedDigit()
                            .kerning(-0.5)
                            .minimumScaleFactor(0.6)
                            .frame(height: 58)
                    }
                    .opacity(watch?.isPaused == true ? 0.7 : 1)
                }
                .lineLimit(1)
                .foregroundStyle(Color.islandTimer)
                .accessibilityElement(children: .combine)
            }
            if showsLaps, let watch, !watch.laps.isEmpty { laps(of: watch) }
        }
        .animation(IslandMotion.contentIn, value: isPaused)
        .animation(IslandMotion.contentIn, value: watch == nil)
        .animation(IslandMotion.contentIn, value: watch?.laps.count)
    }

    private func label(for watch: Stopwatch?) -> String {
        guard let watch else { return "Stopwatch" }
        if watch.isPaused { return "Paused" }
        return watch.laps.isEmpty ? "Stopwatch" : "Lap \(watch.laps.count + 1)"
    }

    /// The newest first, like on an iPhone, the best one green and the worst one red.
    private func laps(of watch: Stopwatch) -> some View {
        let extremes = watch.extremes, count = watch.laps.count
        return ScrollView {
            VStack(spacing: 0) {
                ForEach(watch.laps.indices.reversed(), id: \.self) { index in
                    HStack {
                        Text("Lap \(index + 1)")
                            .foregroundStyle(Color.islandSecondary)
                        Spacer()
                        Text(Self.text(watch.laps[index]))
                            .monospacedDigit()
                            .foregroundStyle(index == extremes?.fastest ? Color.islandBreak : index == extremes?.slowest ? Color.islandCalendar : .white)
                    }
                    .font(.islandTitle)
                    .frame(height: Self.lapHeight)
                    .accessibilityElement(children: .combine)
                    .transition(.blurReplace)
                }
            }
            .padding(.horizontal, 4)
        }
        .modifier(FadesAtEnd(isLong: count > Self.visibleLaps))
        .frame(height: Double(min(count, Self.visibleLaps)) * Self.lapHeight + (count > Self.visibleLaps ? Self.lapHeight / 2 : 0))
    }

    static func text(_ seconds: TimeInterval) -> String {
        // Dates are not exact enough for a round number to stay one.
        let hundredths = Int(seconds * 100 + 0.001), whole = hundredths / 100
        let rest = String(format: "%02d.%02d", whole % 60, hundredths % 100)
        return whole < 3600 ? "\(whole / 60):\(rest)" : String(format: "%d:%02d:%02d", whole / 3600, whole / 60 % 60, whole % 60)
    }
}

/// Draws again while the stopwatch runs, and never while it stands still.
private struct Ticker<Content: View>: View {
    var watch: Stopwatch?
    var step: Double
    @ViewBuilder var content: (TimeInterval) -> Content

    var body: some View {
        let stands = watch?.isPaused ?? true
        TimelineView(.animation(minimumInterval: step, paused: stands)) { context in
            // A schedule that was just paused may still hold an old date.
            content(watch?.elapsed(at: stands ? .now : context.date) ?? 0)
        }
    }
}
