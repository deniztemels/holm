import SwiftUI

/// The whole Home screen while a player has something to play.
struct PlayerSection: View {
    var model: IslandModel

    var body: some View {
        let music = model.music
        if let state = music.state {
            VStack(spacing: 10) {
                HStack(spacing: 16) {
                    Button {
                        music.openPlayer()
                        model.close()
                    } label: {
                        Color.clear
                            .frame(width: model.layout.cover.size, height: model.layout.cover.size)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .help("Show \(state.player.name)")
                    .keyboardReachable(in: .rect(cornerRadius: 20), action: music.openPlayer)
                    .accessibilityLabel("Show \(state.player.name)")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.title)
                            .font(.islandHeadline)
                        Text(state.artist)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    .id(state.title + state.artist)
                    .transition(.blurReplace)
                    .accessibilityElement(children: .combine)
                    Spacer(minLength: 0)
                    WaveformView(isPlaying: state.isPlaying, color: music.tint)
                        .frame(width: 28, height: 18)
                }
                if music.isBlocked {
                    Text("To control music, allow Lately in System Settings › Privacy & Security › Automation.")
                        .font(.islandDetail)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if let progress = music.progress {
                    TrackBar(progress: progress, tint: music.tint.map { Color(nsColor: $0) } ?? .primary, seek: music.seek)
                }
                HStack(spacing: 34) {
                    GlyphButton(title: "Previous", symbol: "backward.fill", glyph: 25, size: 48) { music.send(.previous) }
                    GlyphButton(title: state.isPlaying ? "Pause" : "Play", symbol: state.isPlaying ? "pause.fill" : "play.fill", glyph: 34, size: 56) {
                        music.send(.toggle)
                    }
                    GlyphButton(title: "Next", symbol: "forward.fill", glyph: 25, size: 48) { music.send(.next) }
                }
            }
            .animation(IslandMotion.contentIn, value: state.title + state.artist)
        }
    }
}
