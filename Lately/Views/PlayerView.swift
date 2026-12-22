import SwiftUI

struct PlayerView: View {
    var model: IslandModel
    var namespace: Namespace.ID

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                ArtworkView(track: model.track, cornerRadius: 14)
                    .matchedGeometryEffect(id: "artwork", in: namespace)
                    .frame(width: 60, height: 60)
                    .scaleEffect(model.isPlaying ? 1 : 0.92)
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.track.title)
                        .font(.title3)
                        .bold()
                    Text(model.track.artist)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .contentTransition(.opacity)
                Spacer()
                WaveformView(colors: model.track.colors, isPlaying: model.isPlaying)
                    .frame(width: 28, height: 22)
            }
            PlaybackProgress(elapsed: model.elapsed, duration: model.track.duration)
            PlaybackControls(model: model)
        }
        .padding(.top, 20)
        .task(id: model.isPlaying) { await model.advancePlayback() }
    }
}
