import IslandCore
import SwiftUI

/// The line that is sung stands bright near the top, and all others wait for their turn.
struct LyricsList: View {
    private static let width = IslandLayout.openWidth - 2 * IslandLayout.openPadding
    /// Where the current line stands. One line that is over still shows above it.
    private static let anchor = 58.0

    var lyrics: Lyrics
    var progress: TrackProgress
    var canSeek: Bool
    var seek: (Double) -> Void

    private let metrics: LyricsMetrics
    @State private var height = 298.0
    /// Set while the user looks around. Follows the song again a moment later.
    @State private var scrolled: Double?
    @State private var visits = 0

    init(lyrics: Lyrics, progress: TrackProgress, canSeek: Bool, seek: @escaping (Double) -> Void) {
        self.lyrics = lyrics
        self.progress = progress
        self.canSeek = canSeek
        self.seek = seek
        metrics = LyricsMetrics(lyrics, width: Self.width)
    }

    var body: some View {
        LyricsClock(lyrics: lyrics, progress: progress) { current in
            let offset = scrolled ?? place(of: current)
            ZStack(alignment: .topLeading) {
                ForEach(Array(metrics.lines(from: -offset - 160, to: height - offset + 160)), id: \.self) { index in
                    LyricsRow(
                        line: lyrics.lines[index], end: lyrics.end(of: index), progress: progress,
                        distance: index - (current ?? -1), isBrowsing: scrolled != nil, canSeek: canSeek
                    ) {
                        scrolled = nil
                        seek(lyrics.lines[index].start)
                    }
                    .frame(width: Self.width, height: metrics.heights[index], alignment: .topLeading)
                    .offset(y: metrics.tops[index] + offset)
                    .animation(scrolled == nil ? movement(of: index, from: current) : nil, value: offset)
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .contentShape(.rect)
            .overlay { ScrollWheelReader(followsContent: true) { scroll(by: $0, from: offset) } }
        }
        .onGeometryChange(for: Double.self) { $0.size.height } action: { height = $0 }
        .readableOnGlass()
        .mask {
            LinearGradient(
                stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.13), .init(color: .black, location: 0.68), .init(color: .clear, location: 0.98)],
                startPoint: .top, endPoint: .bottom
            )
        }
        .task(id: visits) {
            guard scrolled != nil else { return }
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { scrolled = nil }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Lyrics")
    }

    private func place(of current: Int?) -> Double {
        Self.anchor - (metrics.tops.indices.contains(current ?? 0) ? metrics.tops[current ?? 0] : 0)
    }

    private func scroll(by points: Double, from offset: Double) {
        scrolled = (offset + points).clamped(to: place(of: lyrics.lines.count - 1)...Self.anchor)
        visits += 1
    }

    /// One line pulls the next one along.
    private func movement(of index: Int, from current: Int?) -> Animation {
        guard !IslandMotion.reduceMotion else { return .easeInOut(duration: 0.15) }
        return .spring(duration: 0.62, bounce: 0.14).delay(Double((index - (current ?? 0)).clamped(to: 0...7)) * 0.035)
    }
}

private struct LyricsRow: View {
    var line: Lyrics.Line
    var end: Double?
    var progress: TrackProgress
    /// Lines until its turn. Negative once it is over.
    var distance: Int
    var isBrowsing: Bool
    var canSeek: Bool
    var action: () -> Void
    @State private var isHovered = false

    private var isCurrent: Bool { distance == 0 }

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .leading) {
                if line.isInterlude {
                    InterludeDots(start: line.start, end: end ?? line.start, progress: progress, isCurrent: isCurrent)
                } else {
                    Text(line.text)
                        .font(.system(size: LyricsMetrics.size, weight: .bold))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .scaleEffect(isCurrent || IslandMotion.reduceMotion ? 1 : 0.97, anchor: .leading)
            .opacity(isCurrent ? 1 : isHovered && canSeek ? 0.85 : isBrowsing ? 0.75 : 0.6)
            .blur(radius: isCurrent || isBrowsing || isHovered ? 0 : min(Double(abs(distance) - 1) * 0.5, 1.4))
            .animation(IslandMotion.reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.5, bounce: 0.1), value: isCurrent)
            .animation(.easeOut(duration: 0.25), value: isBrowsing)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!canSeek)
        .tracksHover($isHovered, animation: .easeOut(duration: 0.15))
        .keyboardReachable(in: .rect(cornerRadius: 8), action: action)
        .accessibilityLabel(line.isInterlude ? "Instrumental" : line.text)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityHint(canSeek ? "Plays from here" : "")
    }
}

/// Three dots fill up one after another until the words come back. So slowly that a few steps a second look smooth.
private struct InterludeDots: View {
    var start: Double
    var end: Double
    var progress: TrackProgress
    var isCurrent: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: IslandMotion.reduceMotion ? 0.5 : 1 / 15, paused: !isCurrent || !progress.isPlaying)) { _ in
            let position = progress.position(at: .now)
            let done = isCurrent ? ((position - start) / max(end - start, 1)).clamped(to: 0...1) : 0
            HStack(spacing: 7) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .frame(width: 10, height: 10)
                        .opacity(0.35 + 0.65 * (done * 3 - Double(index)).clamped(to: 0...1))
                }
            }
            .scaleEffect(isCurrent && !IslandMotion.reduceMotion ? 1.06 - 0.08 * cos((position - start) * .pi / 2) : 1, anchor: .leading)
        }
        .frame(height: LyricsMetrics.interlude)
    }
}
