import IslandCore
import SwiftUI

/// Cover, title and three buttons. Nothing here opens an app or asks for anything, because anybody may stand in front of a locked Mac.
struct LockScreenCard: View {
    var music: MusicStore

    var body: some View {
        if let state = music.state {
            VStack(spacing: 10) {
                HStack(spacing: 14) {
                    cover
                    VStack(alignment: .leading, spacing: 2) {
                        ScrollingText(text: state.title)
                            .font(.islandHeadline)
                        ScrollingText(text: state.artist.isEmpty ? music.playerName : state.artist)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color.islandSecondary)
                    }
                    .lineLimit(1)
                    .id(state.title + state.artist)
                    .transition(.blurReplace)
                    Spacer(minLength: 0)
                }
                HStack(spacing: 34) {
                    GlyphButton(title: "Previous", symbol: "backward.fill", glyph: 22, size: 44) { music.sendQuietly(.previous) }
                        .opacity(state.canSkip ? 1 : 0.35)
                        .disabled(!state.canSkip)
                    GlyphButton(title: state.isPlaying ? "Pause" : "Play", symbol: state.isPlaying ? "pause.fill" : "play.fill", glyph: 30, size: 50) {
                        music.sendQuietly(.toggle)
                    }
                    GlyphButton(title: "Next", symbol: "forward.fill", glyph: 22, size: 44) { music.sendQuietly(.next) }
                        .opacity(state.canSkip ? 1 : 0.35)
                        .disabled(!state.canSkip)
                }
            }
            .foregroundStyle(.white)
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .glassEffect(.regular.tint(.black.opacity(0.35)), in: .rect(cornerRadius: 32))
            .animation(IslandMotion.contentIn, value: state.title + state.artist)
        }
    }

    @ViewBuilder private var cover: some View {
        if let image = music.cover?.image {
            Image(nsImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 54, height: 54)
                .clipShape(.rect(cornerRadius: 12))
                .accessibilityHidden(true)
        }
    }
}
