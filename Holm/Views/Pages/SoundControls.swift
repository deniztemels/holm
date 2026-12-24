import IslandCore
import SwiftUI

/// Where the sound plays and how loud. A click on the output shows the others, and only a click on one of those moves the sound.
struct SoundControls: View {
    var store: AudioStore
    @State private var isChoosing = false

    var body: some View {
        let current = store.outputs.first { $0.id == store.current }
        let others = store.outputs.filter { $0.id != store.current }

        VStack(spacing: 10) {
            VStack(spacing: 4) {
                OutputRow(
                    name: current?.name ?? "No output", symbol: current?.symbol ?? "hifispeaker", isCurrent: true, battery: store.battery,
                    mark: others.isEmpty ? nil : isChoosing ? "checkmark" : "chevron.up.chevron.down"
                ) { isChoosing.toggle() }
                    .disabled(others.isEmpty)
                    .accessibilityHint(others.isEmpty ? "" : "Shows the other outputs")
                if isChoosing {
                    ForEach(others) { output in
                        OutputRow(name: output.name, symbol: output.symbol) {
                            store.select(output)
                            isChoosing = false
                        }
                        .transition(.blurReplace)
                    }
                }
            }
            VolumeSlider(store: store)
        }
        .fixedSize(horizontal: false, vertical: true)
        .animation(IslandMotion.page, value: isChoosing)
        .animation(IslandMotion.page, value: store.current)
        .animation(IslandMotion.page, value: store.battery)
        .task(id: store.current) { await store.followBattery() }
        .onChange(of: others.isEmpty) { if others.isEmpty { isChoosing = false } }
    }
}

/// Lies on the island itself, without a pane. The others are quieter until the pointer is on them.
private struct OutputRow: View {
    var name: String
    var symbol: String
    var isCurrent = false
    var battery: Double?
    var mark: String?
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    // A symbol of several layers stays black if it is first drawn inside of a blurred transition.
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: isCurrent ? 26 : 20))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 40, height: 36)
                Text(name)
                    .font(isCurrent ? .islandHeadline : .islandTitle)
                    .lineLimit(1)
                    .contentTransition(.opacity)
                Spacer(minLength: 0)
                if let battery {
                    BatteryLabel(level: battery)
                        .transition(.blurReplace)
                }
                if let mark {
                    Image(systemName: mark)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isHovered ? Color.white : Color.islandSecondary)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 24)
                }
            }
            .foregroundStyle(isCurrent || isHovered ? Color.white : .white.opacity(0.8))
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered, animation: .easeOut(duration: 0.15))
        .keyboardReachable(in: .rect(cornerRadius: 18), action: action)
        .accessibilityLabel(name)
        .accessibilityValue(battery.map { "Battery \($0.formatted(.percent.precision(.fractionLength(0))))" } ?? "")
        .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
    }
}

/// The small battery tells the number from the volume below it.
private struct BatteryLabel: View {
    var level: Double

    var body: some View {
        HStack(spacing: 5) {
            Text(level, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .monospacedDigit()
                .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText())
            Image(systemName: "battery.\(Int((level * 4).rounded()) * 25)percent")
                .font(.system(size: 15))
        }
        .foregroundStyle(level <= HeadphoneBattery.low ? Color.red : .islandSecondary)
    }
}

private struct VolumeSlider: View {
    var store: AudioStore

    var body: some View {
        let volume = Binding { store.volume ?? 0 } set: { store.setVolume($0) }
        HStack(spacing: 14) {
            Image(systemName: store.volume == 0 ? "speaker.slash.fill" : "speaker.wave.3.fill", variableValue: store.volume)
                .font(.system(size: 17, weight: .medium))
                .contentTransition(.symbolEffect(.replace))
                .animation(IslandMotion.control, value: store.volume == 0)
                .frame(width: 40)
                .accessibilityHidden(true)
            LevelSlider(title: "Volume", value: volume)
        }
            .disabled(store.volume == nil)
            .opacity(store.volume == nil ? 0.4 : 1)
    }
}
