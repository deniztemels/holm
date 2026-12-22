import SwiftUI

struct VolumeEventView: View {
    var volume: Double

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "speaker.wave.3.fill", variableValue: volume)
                .font(.title3)
            Capsule()
                .fill(.white.opacity(0.2))
                .frame(height: 6)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(.white)
                        .scaleEffect(x: volume, anchor: .leading)
                }
                .clipShape(.capsule)
            Text(volume, format: .percent.precision(.fractionLength(0)))
                .font(.callout)
                .monospacedDigit()
        }
        .padding(.horizontal, 16)
        .frame(height: 40)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Volume")
        .accessibilityValue(Text(volume, format: .percent.precision(.fractionLength(0))))
    }
}
