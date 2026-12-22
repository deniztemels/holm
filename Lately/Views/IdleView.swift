import SwiftUI

struct IdleView: View {
    var model: IslandModel
    var namespace: Namespace.ID

    var body: some View {
        Button(action: model.expand) {
            HStack {
                ArtworkView(track: model.track, cornerRadius: 5)
                    .matchedGeometryEffect(id: "artwork", in: namespace)
                    .frame(width: 18, height: 18)
                WaveformView(colors: model.track.colors, isPlaying: model.isPlaying)
                    .frame(width: 16, height: 12)
                Spacer()
                Label("8°", systemImage: "cloud.fill")
                    .font(.callout)
                    .monospacedDigit()
                    .labelIconToTitleSpacing(4)
            }
            .padding(.leading, 4)
            .padding(.trailing, 10)
            .frame(height: 26)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open island")
        .accessibilityValue("Playing \(model.track.title), 8 degrees and cloudy")
    }
}
