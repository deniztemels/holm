import SwiftUI

struct IdleView: View {
    var model: IslandModel

    var body: some View {
        let layout = IslandLayout(mode: .idle, isHovering: model.isHovering)

        Button(action: model.expand) {
            HStack(spacing: 10) {
                WaveformView(colors: [.white, .white], isPlaying: model.isPlaying)
                    .frame(width: 14, height: 10)
                Text("8°")
                    .font(.islandBody)
                    .monospacedDigit()
            }
            .frame(width: layout.width, height: layout.height)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .animation(IslandMotion.control, value: model.isHovering)
        .accessibilityLabel("Open island")
        .accessibilityValue("Playing \(model.track.title), 8 degrees and cloudy")
    }
}
