import SwiftUI

struct PlaybackControls: View {
    var model: IslandModel

    var body: some View {
        HStack(spacing: 6) {
            Button("Previous", systemImage: "backward.fill", action: previous)
                .frame(width: 30, height: 34)
            Button(
                model.isPlaying ? "Pause" : "Play",
                systemImage: model.isPlaying ? "pause.fill" : "play.fill",
                action: model.togglePlayback
            )
            .font(.system(size: 22))
            .contentTransition(.symbolEffect(.replace))
            .frame(width: 34, height: 34)
            Button("Next", systemImage: "forward.fill", action: next)
                .frame(width: 30, height: 34)
        }
        .font(.system(size: 15))
        .labelStyle(.iconOnly)
        .buttonStyle(PressableButtonStyle())
    }

    private func previous() { model.skipTrack(by: -1) }
    private func next() { model.skipTrack(by: 1) }
}
