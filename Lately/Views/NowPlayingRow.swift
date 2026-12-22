import SwiftUI

struct NowPlayingRow: View {
    var model: IslandModel

    var body: some View {
        HStack(spacing: 12) {
            ArtworkView(track: model.track, cornerRadius: 12)
                .frame(width: 46, height: 46)
                .scaleEffect(model.isPlaying ? 1 : 0.9)
            VStack(alignment: .leading, spacing: 3) {
                Text(model.track.title)
                    .font(.islandTitle)
                Text(model.track.artist)
                    .font(.islandBody)
                    .foregroundStyle(.secondary)
                Capsule()
                    .fill(.controlFill(.control))
                    .frame(height: 3)
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(.primary)
                            .scaleEffect(x: model.elapsed / model.track.duration, anchor: .leading)
                    }
                    .clipShape(.capsule)
                    .padding(.top, 2)
                    .accessibilityHidden(true)
            }
            .lineLimit(1)
            .contentTransition(.opacity)
            PlaybackControls(model: model)
                .padding(.leading, 10)
        }
        .task(id: model.isPlaying) { await model.advancePlayback() }
    }
}
