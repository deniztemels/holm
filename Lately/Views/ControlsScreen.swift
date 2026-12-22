import IslandCore
import SwiftUI

/// Volume, output and the state of the Mac, without another tap in between.
struct ControlsScreen: View {
    var model: IslandModel

    var body: some View {
        VStack(spacing: IslandLayout.cardSpacing) {
            SoundCard(store: model.audio, listener: model.microphone.listener)
            SystemCards(store: model.system, order: 1)
        }
    }
}

/// Where the sound plays, how loud, and where else it could go.
struct SoundCard: View {
    /// More than these no longer fit beside the name.
    private static let shortcuts = 3

    var store: AudioStore
    /// The app that uses the microphone.
    var listener: String?
    var order = 0
    @State private var showsAll = false

    var body: some View {
        let current = store.outputs.first { $0.id == store.current }
        let others = store.outputs.filter { $0.id != store.current }

        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: current?.symbol ?? "speaker.wave.2.fill")
                    .font(.system(size: 24, weight: .medium))
                    .frame(width: 48, height: 48)
                    .background(.white.opacity(0.1), in: .circle)
                    .contentTransition(.symbolEffect(.replace))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(current?.name ?? "No output")
                        .font(.islandTitle)
                    Text(store.volume.map { $0 == 0 ? "Muted" : "Playing here" } ?? "Sets its own volume")
                        .font(.islandDetail)
                        .foregroundStyle(Color.islandSecondary)
                }
                .lineLimit(1)
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    if others.count <= Self.shortcuts {
                        ForEach(others) { output in
                            CircleButton(title: output.name, symbol: output.symbol, size: 34) { store.select(output) }
                        }
                    } else {
                        CircleButton(title: "Other outputs", symbol: "chevron.down", isOn: showsAll, size: 34) { showsAll.toggle() }
                    }
                }
            }
            if showsAll, others.count > Self.shortcuts {
                VStack(spacing: 2) {
                    ForEach(others) { output in
                        Button { choose(output) } label: { DetailRow(title: output.name, symbol: output.symbol) }
                            .buttonStyle(PressableButtonStyle())
                            .keyboardReachable(in: .rect(cornerRadius: 24)) { choose(output) }
                    }
                }
                .transition(.blurReplace)
            }
            VolumeSlider(store: store)
            if let listener {
                Label("\(listener) is using the microphone", systemImage: "mic.fill")
                    .font(.islandDetail)
                    .foregroundStyle(.orange)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.blurReplace)
            }
        }
        .animation(IslandMotion.contentIn, value: listener)
        .card(order)
        .fixedSize(horizontal: false, vertical: true)
        .animation(IslandMotion.page, value: showsAll)
        .animation(IslandMotion.page, value: store.current)
    }

    private func choose(_ output: AudioOutput) {
        store.select(output)
        showsAll = false
    }
}

struct VolumeSlider: View {
    var store: AudioStore

    var body: some View {
        let volume = Binding { store.volume ?? 0 } set: { store.setVolume($0) }
        LevelSlider(title: "Volume", low: "speaker.fill", high: "speaker.wave.3.fill", value: volume)
            .disabled(store.volume == nil)
            .opacity(store.volume == nil ? 0.4 : 1)
    }
}
