import IslandCore
import SwiftUI

/// The player of the Now page. Leaves room for the cover, which travels above all states.
struct PlayerSection: View {
    /// Between the cover and the title.
    private static let gap = 16.0

    var model: IslandModel

    var body: some View {
        let music = model.music
        if let state = music.state {
            let lyrics = model.showsLyrics ? model.lyrics.lyrics(for: LyricsStore.track(of: state)) : nil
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
                            ArtistLine(
                                artist: state.artist.isEmpty ? music.playerName : state.artist, lyrics: lyrics,
                                progress: music.progress
                            ) { model.open(.lyrics) }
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
                if music.isBlocked, state.player != nil {
                    Text("To control music, allow Holm in System Settings › Privacy & Security › Automation.")
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .readableOnGlass()
                }
                if let progress = music.progress {
                    TrackBar(progress: progress, seek: music.seek)
                        .allowsHitTesting(state.canSeek)
                        .readableOnGlass()
                }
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
            }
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

/// The artist, or the words that are sung right now.
private struct ArtistLine: View {
    var artist: String
    var lyrics: Lyrics?
    var progress: TrackProgress?
    var open: () -> Void

    var body: some View {
        if let lyrics, let progress, progress.isPlaying {
            LyricsClock(lyrics: lyrics, progress: progress) { index in
                let line = index.map { lyrics.lines[$0].text } ?? ""
                Button(action: open) {
                    ZStack(alignment: .leading) {
                        Text(line.isEmpty ? artist : line)
                            .foregroundStyle(line.isEmpty ? Color.islandSecondary : .white.opacity(0.88))
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(line.isEmpty ? -1 : index)
                            .transition(.blurReplace)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .animation(IslandMotion.contentIn, value: line)
                .accessibilityHint("Shows the lyrics")
            }
            .font(.system(size: 16, weight: .medium))
        } else {
            ScrollingText(text: artist)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Color.islandSecondary)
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
