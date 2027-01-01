import IslandCore
import SwiftUI

/// Battery, processor, memory and disk, each as a ring around its number. Color means that something charges or needs a look.
struct SystemFigures: View {
    var store: SystemStore

    var body: some View {
        let reading = store.reading
        HStack(spacing: 0) {
            if let battery = store.battery {
                let isLow = !battery.activities.isEmpty
                Figure(
                    title: "Battery", number: percent(battery.level), unit: "%", value: battery.level,
                    color: isLow ? .red : battery.isPluggedIn ? .islandBattery : .white,
                    time: battery.timeLeft, isCharging: battery.isPluggedIn
                )
            }
            Figure(
                title: "CPU", number: percent(reading.processor), unit: "%", value: reading.processor,
                color: reading.processor > SystemReading.processorLimit ? .red : .white
            )
            Figure(title: "Memory", number: percent(reading.memory), unit: "%", value: reading.memory, color: .white)
            disk(reading.disk)
        }
        // The names may be wider than the rings, and the corners of the island leave room for them.
        .padding(.horizontal, -8)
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
        guard let bytes = store.diskFree else { return Figure(title: "Disk", number: percent(used), unit: "%", value: used, color: color) }
        let gigabytes = Double(bytes) / 1_000_000_000
        // The ring shows what the number says, so here it is what is free.
        // Gigabytes without decimals, which would say nothing.
        let number = gigabytes < 1000 ? "\(Int(gigabytes))" : String(format: "%.1f", gigabytes / 1000)
        return Figure(title: "Disk free", number: number, unit: gigabytes < 1000 ? "GB" : "TB", value: 1 - used, color: color)
    }

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))" }
}

private struct Figure: View {
    private static let size = 58.0

    var title: String
    var number: String
    var unit: String
    /// How full the ring is.
    var value: Double
    var color: Color
    /// Only a battery has one: until it is empty, or full while it charges.
    var time: String?
    var isCharging = false

    var body: some View {
        VStack(spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(number)
                    .font(.system(size: 18, weight: .semibold))
                    .monospacedDigit()
                    .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText())
                Text(unit)
                    .font(.system(size: 11, weight: .semibold))
            }
            .lineLimit(1)
            // Three digits with a unit just fit.
            .minimumScaleFactor(0.7)
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .frame(width: Self.size, height: Self.size)
            .background { ProgressRing(value: value, color: color, lineWidth: 4) }
            .smoked(in: .circle, 0.42)
            // A name with hours and minutes is too long for its place, and the ring already says that it is a battery.
            ViewThatFits(in: .horizontal) {
                name(time.map { "\(title) \($0)" } ?? title)
                name(time ?? title)
            }
            .frame(height: 15)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel(title)
        .accessibilityValue("\(number) \(unit)" + (time.map { ", \($0) \(isCharging ? "until full" : "left")" } ?? ""))
    }

    private func name(_ text: String) -> some View {
        HStack(spacing: 4) {
            if isCharging {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(color)
            }
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.82))
                .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText())
        }
        .fixedSize()
    }
}
