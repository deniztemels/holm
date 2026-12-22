import SwiftUI

struct SoundScreen: View {
    var store: AudioStore

    var body: some View {
        VStack(spacing: 10) {
            VolumeSlider(store: store)
            VStack(spacing: 2) {
                ForEach(store.outputs) { output in
                    let isSelected = output.id == store.current
                    Button { store.select(output) } label: {
                        DetailRow(title: output.name, symbol: output.symbol, isSelected: isSelected)
                    }
                    .buttonStyle(PressableButtonStyle())
                    .keyboardReachable(in: .rect(cornerRadius: 13)) { store.select(output) }
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }
}

struct VolumeSlider: View {
    var store: AudioStore

    var body: some View {
        let volume = Binding { store.volume ?? 0 } set: { store.setVolume($0) }
        VStack(spacing: 4) {
            LevelSlider(title: "Volume", symbol: store.volume == 0 ? "speaker.slash.fill" : "speaker.wave.3.fill", value: volume)
                .disabled(store.volume == nil)
            if store.volume == nil {
                Text("This output sets its own volume.")
                    .font(.islandDetail)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
