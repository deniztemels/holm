import SwiftUI

struct VolumeEventView: View {
    var volume: Double

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "speaker.wave.3.fill", variableValue: volume)
                .font(.islandTitle)
            Capsule()
                .fill(.white.opacity(0.22))
                .frame(height: 5)
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(.white)
                        .scaleEffect(x: volume, anchor: .leading)
                }
                .clipShape(.capsule)
        }
        .padding(.horizontal, 18)
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Volume")
        .accessibilityValue(Text(volume, format: .percent.precision(.fractionLength(0))))
    }
}
