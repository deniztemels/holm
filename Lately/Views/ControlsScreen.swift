import SwiftUI

/// Volume, output and the state of the Mac, without another tap in between.
struct ControlsScreen: View {
    var model: IslandModel

    var body: some View {
        VStack(spacing: 18) {
            SoundControls(store: model.audio)
            SystemRings(store: model.system)
        }
    }
}

/// The current output stands below the slider and opens into the list of all outputs.
struct SoundControls: View {
    var store: AudioStore
    /// Where to choose an output. Without it the list opens in place.
    var chooseElsewhere: (() -> Void)?
    @State private var showsOutputs = false

    var body: some View {
        VStack(spacing: 10) {
            VolumeSlider(store: store)
            if showsOutputs {
                VStack(spacing: 2) {
                    ForEach(store.outputs) { output in
                        let isSelected = output.id == store.current
                        Button { choose(output) } label: {
                            DetailRow(title: output.name, symbol: output.symbol, isSelected: isSelected)
                        }
                        .buttonStyle(PressableButtonStyle())
                        .keyboardReachable(in: .rect(cornerRadius: 24)) { choose(output) }
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .transition(.blurReplace)
            } else if let output = store.outputs.first(where: { $0.id == store.current }) {
                Button(action: showOutputs) {
                    HStack(spacing: 7) {
                        Image(systemName: output.symbol)
                        Text(output.name)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color.islandSecondary)
                    }
                    .font(.islandBody)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .smoked(in: .capsule)
                    .contentShape(.capsule)
                }
                .buttonStyle(PressableButtonStyle())
                .keyboardReachable(in: .capsule, action: showOutputs)
                .accessibilityLabel("Output: \(output.name)")
                .transition(.blurReplace)
            }
        }
        .animation(IslandMotion.page, value: showsOutputs)
    }

    private func showOutputs() {
        if let chooseElsewhere { chooseElsewhere() } else { showsOutputs = true }
    }

    private func choose(_ output: AudioOutput) {
        store.select(output)
        showsOutputs = false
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
                    .foregroundStyle(Color.islandSecondary)
            }
        }
    }
}
