import IslandCore
import SwiftUI

/// The line that is sung stands bright near the top, and all others wait for their turn.
struct LyricsList: View {
    private static let width = IslandLayout.openWidth - 2 * IslandLayout.openPadding
    /// Where the current line stands. One line that is over still shows above it.
    private static let anchor = 58.0
    /// Until every line has come to rest, the last of them included.
    private static let settling = 1.1

    var lyrics: Lyrics
    var progress: TrackProgress
    var canSeek: Bool
    var seek: (Double) -> Void

    @State private var height = 298.0
    /// Set while the user looks around. Follows the song again a moment later.
    @State private var scrolled: Double?
    @State private var visits = 0
    /// What is on the screen. It follows the song a moment late, so that lines from below are there before they move.
    @State private var stand: Stand?
    @State private var settling: Task<Void, Never>?

    private struct Stand: Equatable {
        var current: Int?
        var offset: Double
        var rows: Range<Int>
        /// How the lines got here.
        var move = Move.none
    }

    private enum Move {
        case none
        /// One line pulls the next one along.
        case turn
        /// To another part of the song, all lines as one.
        case jump
    }

    private struct Goal: Equatable {
        var current: Int?
        var offset: Double
        var isBrowsing: Bool
        var height: Double
    }

    private var metrics: LyricsMetrics { .of(lyrics, width: Self.width) }

    var body: some View {
        LyricsClock(lyrics: lyrics, progress: progress) { current in
            let goal = Goal(current: current, offset: scrolled ?? place(of: current), isBrowsing: scrolled != nil, height: height)
            lines(at: stand ?? Stand(current: current, offset: goal.offset, rows: rows(around: goal.offset)))
                .onChange(of: goal, initial: true) { old, new in follow(new, isFirst: old == new) }
                .overlay { ScrollWheelReader(followsContent: true) { scroll(by: $0, from: goal.offset) } }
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
        .onDisappear { settling?.cancel() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Lyrics")
    }

    private func lines(at stand: Stand) -> some View {
        let metrics = metrics
        return ZStack(alignment: .topLeading) {
            ForEach(Array(stand.rows), id: \.self) { index in
                LyricsRow(
                    line: lyrics.lines[index], end: lyrics.end(of: index), progress: progress,
                    distance: index - (stand.current ?? -1), isBrowsing: scrolled != nil, canSeek: canSeek
                ) {
                    scrolled = nil
                    seek(lyrics.lines[index].start)
                }
                .frame(width: Self.width, height: metrics.heights[index], alignment: .topLeading)
                .offset(y: metrics.tops[index] + stand.offset)
                .animation(animation(of: index, in: stand), value: stand.offset)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .contentShape(.rect)
    }

    // MARK: Following the song

    /// A line can only slide in from below if it already waits there, and one that leaves has to stay until it is out of sight.
    /// So the lines of both places are there first, and only then all of them move.
    private func follow(_ goal: Goal, isFirst: Bool) {
        let rows = rows(around: goal.offset)
        settling?.cancel()
        guard let stand, !isFirst, !goal.isBrowsing, stand.offset != goal.offset else {
            self.stand = Stand(current: goal.current, offset: goal.offset, rows: rows)
            return
        }
        self.stand?.rows = min(stand.rows.lowerBound, rows.lowerBound)..<max(stand.rows.upperBound, rows.upperBound)
        let isTurn = goal.current == (stand.current ?? -1) + 1
        settling = Task {
            // The next frame. In the same one the new lines would appear at their final place.
            try? await Task.sleep(for: .milliseconds(8))
            guard !Task.isCancelled else { return }
            self.stand?.current = goal.current
            self.stand?.offset = goal.offset
            self.stand?.move = isTurn ? .turn : .jump
            try? await Task.sleep(for: .seconds(Self.settling))
            guard !Task.isCancelled else { return }
            self.stand?.rows = rows
        }
    }

    private func rows(around offset: Double) -> Range<Int> { metrics.lines(from: -offset - 160, to: height - offset + 160) }

    private func place(of current: Int?) -> Double {
        let tops = metrics.tops
        return Self.anchor - (tops.indices.contains(current ?? 0) ? tops[current ?? 0] : 0)
    }

    private func scroll(by points: Double, from offset: Double) {
        scrolled = (offset + points).clamped(to: place(of: lyrics.lines.count - 1)...Self.anchor)
        visits += 1
    }

    private func animation(of index: Int, in stand: Stand) -> Animation? {
        guard stand.move != .none else { return nil }
        guard !IslandMotion.reduceMotion else { return .easeInOut(duration: 0.15) }
        let delay = stand.move == .turn ? Double((index - (stand.current ?? 0)).clamped(to: 0...7)) * 0.035 : 0
        return .spring(duration: 0.62, bounce: stand.move == .turn ? 0.14 : 0.06).delay(delay)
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
