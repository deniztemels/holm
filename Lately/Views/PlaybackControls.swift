import SwiftUI

struct PlaybackControls: View {
    var model: IslandModel

    var body: some View {
        HStack(spacing: 30) {
            Button("Previous", systemImage: "backward.fill", action: previous)
            Button(
                model.isPlaying ? "Pause" : "Play",
                systemImage: model.isPlaying ? "pause.fill" : "play.fill",
                action: model.togglePlayback
            )
            .font(.title)
            .contentTransition(.symbolEffect(.replace))
            .frame(width: 32, height: 32)
            Button("Next", systemImage: "forward.fill", action: next)
        }
        .font(.title2)
        .labelStyle(.iconOnly)
        .buttonStyle(PressableButtonStyle())
    }

    private func previous() { model.skipTrack(by: -1) }
    private func next() { model.skipTrack(by: 1) }
}
