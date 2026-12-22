import IslandCore
import SwiftUI

/// Battery, processor, memory and disk as four round gauges. Color means that something charges or needs a look.
struct SystemGauges: View {
    var store: SystemStore

    var body: some View {
        let reading = store.reading
        HStack(spacing: 0) {
            if let battery = store.battery {
                let isLow = !battery.activities.isEmpty
                RoundGauge(
                    title: "Battery", symbol: battery.isPluggedIn ? "bolt.fill" : "battery.100percent", value: battery.level,
                    text: percent(battery.level), color: isLow ? .red : battery.isPluggedIn ? .islandBreak : .white
                )
                Spacer(minLength: 0)
            }
            RoundGauge(
                title: "Processor", symbol: "cpu", value: reading.processor, text: percent(reading.processor),
                color: reading.processor > SystemReading.processorLimit ? .red : .white
            )
            Spacer(minLength: 0)
            RoundGauge(title: "Memory", symbol: "memorychip", value: reading.memory, text: percent(reading.memory), color: .white)
            Spacer(minLength: 0)
            RoundGauge(
                title: store.diskFree == nil ? "Disk" : "Free on disk", symbol: "internaldrive", value: reading.disk,
                text: store.diskFree.map(size) ?? percent(reading.disk), color: reading.disk > SystemReading.diskLimit ? .red : .white
            )
        }
        .onAppear { store.beginWatching() }
        .onDisappear { store.endWatching() }
    }

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }

    /// Without decimals, which would not fit and say nothing.
    private func size(_ bytes: Int64) -> String {
        let gigabytes = Double(bytes) / 1_000_000_000
        return gigabytes < 1000 ? "\(Int(gigabytes)) GB" : String(format: "%.1f TB", gigabytes / 1000)
    }
}

/// Carries its own dark ground, so it reads over any window.
private struct RoundGauge: View {
    var title: String
    var symbol: String
    var value: Double
    var text: String
    var color: Color

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: symbol)
                .symbolRenderingMode(.monochrome)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color == .white ? .islandSecondary : color)
                .frame(height: 14)
            Text(text)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 9)
        .frame(width: 70, height: 70)
        .background(.black.opacity(0.7), in: .circle)
        .overlay { ProgressRing(value: value, color: color, lineWidth: 3.5) }
        .animation(IslandMotion.control, value: text)
        .help(title)
        .accessibilityElement()
        .accessibilityLabel(title)
        .accessibilityValue(text)
    }
}
