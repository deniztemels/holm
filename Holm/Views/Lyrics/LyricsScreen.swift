import IslandCore
import SwiftUI

/// The song on top and its words below, as in Apple's Music. The cover comes along from the player and gets smaller.
struct LyricsScreen: View {
    static let height = 384.0
    private static let gap = 12.0

    var model: IslandModel

    var body: some View {
        let music = model.music
        let track = LyricsStore.track(of: music.state)

        VStack(spacing: 0) {
            HStack(spacing: Self.gap) {
                Button(action: goBack) {
                    HStack(spacing: Self.gap) {
                        Color.clear
                            .frame(width: IslandLayout.lyricsCover, height: IslandLayout.lyricsCover)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(music.state?.title ?? "")
                                .font(.islandTitle)
                            Text(music.state?.artist ?? "")
                                .font(.islandDetail)
                                .foregroundStyle(Color.islandSecondary)
                        }
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id(track)
                        .transition(.blurReplace)
                        .modifier(ClearOfCover(
                            model: model, leading: IslandLayout.openPadding + IslandLayout.lyricsCover + Self.gap - IslandLayout.openWidth / 2,
                            trailing: IslandLayout.openWidth / 2, distance: Self.gap, fullWidth: IslandLayout.openWidth
                        ))
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                CircleButton(title: "Back", symbol: "chevron.down", size: 32, action: goBack)
            }
            .readableOnGlass()
            ZStack {
                if let lyrics = model.lyrics.lyrics(for: track), let progress = music.progress {
                    LyricsList(lyrics: lyrics, progress: progress, canSeek: music.state?.canSeek == true, seek: music.seek)
                        .id(track)
                        .transition(.blurReplace)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The words melt into the lower edge instead of ending above it.
            .padding(.bottom, -IslandLayout.openPadding)
        }
        .frame(height: Self.height - 2 * IslandLayout.openPadding)
        .animation(IslandMotion.contentIn, value: track)
        .animation(IslandMotion.contentIn, value: model.lyrics.answer(for: track))
        // The next song may have no words, and then there is nothing to see here.
        .onChange(of: isOver) { if isOver { goBack() } }
    }

    private var isOver: Bool {
        guard model.showsLyrics, let track = LyricsStore.track(of: model.music.state) else { return true }
        return model.lyrics.answer(for: track) == LyricsStore.Answer.none || model.lyrics.unreachable == track
    }

    private func goBack() {
        if model.screen == .lyrics { model.open(.home) }
    }
}
