import IslandCore
import SwiftUI

/// The player of the Now page. Leaves room for the cover, which travels above all states.
struct PlayerSection: View {
    /// Between the cover and the title.
    private static let gap = 16.0

    var model: IslandModel
    /// The song before this one had words.
    @State private var hadLine = false

    var body: some View {
        let music = model.music
        if let state = music.state {
            let track = LyricsStore.track(of: state)
            let lyrics = model.showsLyrics ? model.lyrics.lyrics(for: track) : nil
            // Between two songs nobody knows yet. The line keeps its place until then, or the island would jump twice.
            let isWaiting = model.showsLyrics && track != nil && model.lyrics.answer(for: track) == nil && model.lyrics.unreachable != track
            let showsLine = music.progress != nil && (lyrics != nil || (isWaiting && hadLine))
            VStack(spacing: 10) {
                HStack(spacing: Self.gap) {
                    Button {
                        music.openPlayer()
                        model.close()
                    } label: {
                        Color.clear
                            .frame(width: IslandLayout.openCover, height: IslandLayout.openCover)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .onGeometryChange(for: Double.self) { $0.frame(in: .named(OpenView.space)).minY } action: { top in
                        Task { model.coverMoved(to: top) }
                    }
                    .help("Show \(music.playerName)")
                    .keyboardReachable(in: .rect(cornerRadius: 20), action: music.openPlayer)
                    .accessibilityLabel("Show \(music.playerName)")
                    VStack(alignment: .leading, spacing: 2) {
                        ScrollingText(text: state.title)
                            .font(.islandHeadline)
                        NextSongLine(title: music.nextSong, progress: music.progress) {
                            ScrollingText(text: state.artist.isEmpty ? music.playerName : state.artist)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Color.islandSecondary)
                        }
                    }
                    .lineLimit(1)
                    .id(state.title + state.artist)
                    .transition(.blurReplace)
                    .modifier(ClearOfCover(
                        model: model, leading: IslandLayout.openPadding + IslandLayout.openCover + Self.gap - IslandLayout.openWidth / 2,
                        trailing: IslandLayout.openWidth / 2, distance: Self.gap, fullWidth: IslandLayout.openWidth
                    ))
                    .accessibilityElement(children: .combine)
                    if let isFavorite = music.modes.isFavorite {
                        GlyphButton(title: isFavorite ? "Undo Favorite" : "Favorite", symbol: isFavorite ? "star.fill" : "star", glyph: 15, size: 32, action: music.toggleFavorite)
                            .opacity(isFavorite ? 1 : 0.7)
                            .padding(.trailing, -10)
                            .transition(.blurReplace)
                    }
                    WaveformView(isPlaying: state.isPlaying, color: music.tint)
                        .frame(width: 28, height: 18)
                }
                .readableOnGlass()
                // Keeps its place for a stream without an end, so the buttons below stay where the hand expects them.
                ZStack {
                    if let progress = music.progress {
                        TrackBar(progress: progress, seek: music.seek)
                            .allowsHitTesting(state.canSeek)
                            .readableOnGlass()
                            .transition(.opacity)
                    }
                }
                .frame(height: TrackBar.height)
                HStack(spacing: 34) {
                    GlyphButton(title: "Previous", symbol: "backward.fill", glyph: 25, size: 48) { music.send(.previous) }
                        .modifier(Unavailable(isActive: !state.canSkip))
                    GlyphButton(title: state.isPlaying ? "Pause" : "Play", symbol: state.isPlaying ? "pause.fill" : "play.fill", glyph: 34, size: 56) {
                        music.send(.toggle)
                    }
                    GlyphButton(title: "Next", symbol: "forward.fill", glyph: 25, size: 48) { music.send(.next) }
                        .modifier(Unavailable(isActive: !state.canSkip))
                }
                .frame(maxWidth: .infinity)
                .overlay(alignment: .leading) {
                    if lyrics != nil, music.progress != nil {
                        GlyphButton(title: "Lyrics", symbol: "quote.bubble.fill", glyph: 15, size: 36) { model.open(.lyrics) }
                            .smoked(in: .circle)
                            .transition(.blurReplace)
                    }
                }
                .overlay(alignment: .trailing) {
                    let output = model.audio.outputs.first { $0.id == model.audio.current }
                    GlyphButton(title: "Sound", symbol: output?.symbol ?? "speaker.wave.2.fill", glyph: 16, size: 36) { model.open(.controls) }
                        // A pale symbol disappears over a white window.
                        .smoked(in: .circle)
                }
                .readableOnGlass()
                // Whatever may be missing comes below the buttons.
                if showsLine {
                    ZStack {
                        if let lyrics, let progress = music.progress {
                            SungLine(lyrics: lyrics, progress: progress) { model.open(.lyrics) }
                                .readableOnGlass()
                                .transition(.blurReplace)
                        }
                    }
                    .frame(height: SungLine.height)
                    .transition(.blurReplace)
                }
                if music.isBlocked, state.player != nil {
                    Text("To control music, allow Holm in System Settings › Privacy & Security › Automation.")
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .readableOnGlass()
                }
            }
            .onChange(of: isWaiting ? nil : lyrics != nil, initial: true) { _, hasLine in if let hasLine { hadLine = hasLine } }
            .animation(IslandMotion.contentIn, value: showsLine)
            .animation(IslandMotion.contentIn, value: music.progress == nil)
            .animation(IslandMotion.contentIn, value: state.title + state.artist)
            .animation(IslandMotion.contentIn, value: lyrics == nil)
            .animation(IslandMotion.contentIn, value: music.modes.isFavorite)
        }
    }
}

/// Says in the last seconds what comes next, in the place of the artist.
private struct NextSongLine<Content: View>: View {
    private static var notice: Double { 10 }

    var title: String?
    var progress: TrackProgress?
    @ViewBuilder var content: Content

    var body: some View {
        if let title, let progress, let moment = progress.date(at: progress.duration - Self.notice) {
            TimelineView(MomentSchedule(moments: [moment])) { _ in
                let isEnding = progress.position(at: .now) >= progress.duration - Self.notice - 0.1
                ZStack(alignment: .leading) {
                    if isEnding {
                        ScrollingText(text: "Next: \(title)")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Color.islandSecondary)
                            .transition(.blurReplace)
                    } else {
                        content
                            .transition(.blurReplace)
                    }
                }
                .animation(IslandMotion.contentIn, value: isEnding)
            }
        } else {
            content
        }
    }
}

/// The words that are sung right now, in a line of their own. It keeps its height, so nothing moves when the singer rests.
private struct SungLine: View {
    static let height = 42.0

    var lyrics: Lyrics
    var progress: TrackProgress
    var open: () -> Void

    var body: some View {
        LyricsClock(lyrics: lyrics, progress: progress) { index in
            let line = index.map { lyrics.lines[$0].text } ?? ""
            Button(action: open) {
                ZStack(alignment: .leading) {
                    if line.isEmpty {
                        Image(systemName: "ellipsis")
                            .foregroundStyle(Color.islandSecondary)
                            .transition(.blurReplace)
                    } else {
                        // Two sizes and no more, or the words would grow and shrink with every line.
                        ViewThatFits(in: .horizontal) {
                            Text(line)
                                .lineLimit(1)
                                .fixedSize()
                            Text(line)
                                .font(.system(size: 17, weight: .bold))
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                        }
                        .id(index)
                        .transition(.blurReplace)
                    }
                }
                .font(.system(size: 22, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: Self.height, maxHeight: Self.height, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(PressableButtonStyle())
            .keyboardReachable(in: .rect(cornerRadius: 8), action: open)
            .animation(IslandMotion.contentIn, value: index)
            .accessibilityLabel(line.isEmpty ? "Instrumental" : line)
            .accessibilityHint("Shows the lyrics")
        }
    }
}

/// Most videos have nothing before or after them.
private struct Unavailable: ViewModifier {
    var isActive: Bool

    func body(content: Content) -> some View {
        content
            .disabled(isActive)
            .opacity(isActive ? 0.35 : 1)
    }
}
