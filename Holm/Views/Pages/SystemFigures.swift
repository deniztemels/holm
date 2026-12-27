import IslandCore
import SwiftUI

/// Battery, processor, memory and disk as a small name over a large number. Color means that something charges or needs a look.
struct SystemFigures: View {
    var store: SystemStore

    var body: some View {
        let reading = store.reading
        HStack(alignment: .top, spacing: 0) {
            if let battery = store.battery {
                let isLow = !battery.activities.isEmpty
                Figure(
                    title: "Battery", number: percent(battery.level), unit: "%",
                    color: isLow ? .red : battery.isPluggedIn ? .islandBattery : .white,
                    note: battery.timeLeft, noteMeaning: battery.isPluggedIn ? "until full" : "left"
                )
                Spacer(minLength: 0)
            }
            Figure(
                title: "CPU", number: percent(reading.processor), unit: "%",
                color: reading.processor > SystemReading.processorLimit ? .red : .white
            )
            Spacer(minLength: 0)
            Figure(title: "Memory", number: percent(reading.memory), unit: "%", color: .white)
            Spacer(minLength: 0)
            disk(reading.disk)
        }
        // Lies on the clearest part of the glass. A second halo, closer to the digits, instead of a pane or more black.
        .compositingGroup()
        .shadow(color: .black.opacity(0.9), radius: 3)
        .shadow(color: .black.opacity(0.7), radius: 8)
        .animation(IslandMotion.control, value: reading)
        .animation(IslandMotion.control, value: store.battery)
        .onAppear { store.beginWatching() }
        .onDisappear { store.endWatching() }
    }

    private func disk(_ used: Double) -> some View {
        let color: Color = used > SystemReading.diskLimit ? .red : .white
        guard let bytes = store.diskFree else { return Figure(title: "Disk", number: percent(used), unit: "%", color: color) }
        let gigabytes = Double(bytes) / 1_000_000_000
        // Gigabytes without decimals, which would say nothing.
        let number = gigabytes < 1000 ? "\(Int(gigabytes))" : String(format: "%.1f", gigabytes / 1000)
        return Figure(title: "Disk free", number: number, unit: gigabytes < 1000 ? " GB" : " TB", color: color)
    }

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))" }
}

private struct Figure: View {
    var title: String
    var number: String
    var unit: String
    var color: Color
    var note: String?
    /// Only for VoiceOver. On screen the color says it.
    var noteMeaning = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(number)
                    .font(.system(size: 25, weight: .medium))
                    .monospacedDigit()
                    .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText())
                Text(unit)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(color)
            if let note {
                Text(note)
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.75))
                    .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText())
            }
        }
        .fixedSize()
        // One digit more must not push the others aside.
        .frame(minWidth: 52, alignment: .leading)
        .accessibilityElement()
        .accessibilityLabel(title)
        .accessibilityValue(number + unit + (note.map { ", \($0) \(noteMeaning)" } ?? ""))
    }
}
