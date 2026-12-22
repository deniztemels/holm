import SwiftUI

/// Track, controls and volume. Only on screen while a player has something to play.
struct PlayerSection: View {
    var music: MusicStore
    var audio: AudioStore

    var body: some View {
        if let state = music.state {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Artwork(image: music.artwork)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(state.title)
                            .font(.islandTitle)
                        Text(state.artist)
                            .font(.islandDetail)
                            .foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    .contentTransition(.opacity)
                    .accessibilityElement(children: .combine)
                    Spacer(minLength: 0)
                    CircleButton(title: "Previous", symbol: "backward.fill", size: 30) { music.send(.previous) }
                    CircleButton(title: state.isPlaying ? "Pause" : "Play", symbol: state.isPlaying ? "pause.fill" : "play.fill") {
                        music.send(.toggle)
                    }
                    CircleButton(title: "Next", symbol: "forward.fill", size: 30) { music.send(.next) }
                }
                if music.isBlocked {
                    Text("To control music, allow Lately in System Settings › Privacy & Security › Automation.")
                        .font(.islandDetail)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if audio.volume != nil { VolumeSlider(store: audio) }
            }
        }
    }
}

private struct Artwork: View {
    var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 17, weight: .medium))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.controlFill(.control))
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(.rect(cornerRadius: 11))
        .accessibilityHidden(true)
    }
}
