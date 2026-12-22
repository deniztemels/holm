import IslandCore
import SwiftUI

struct SystemScreen: View {
    var store: SystemStore

    var body: some View {
        HStack(spacing: 8) {
            MetricTile(name: "CPU", value: store.reading.processor, limit: SystemReading.processorLimit)
            MetricTile(name: "Memory", value: store.reading.memory)
            MetricTile(name: "Disk", value: store.reading.disk, limit: SystemReading.diskLimit)
            if let battery = store.battery {
                MetricTile(name: battery.isPluggedIn ? "Charging" : "Battery", value: battery.level, warns: !battery.activities.isEmpty)
            }
        }
        .onAppear { store.isWatched = true }
        .onDisappear { store.isWatched = false }
    }
}

private struct MetricTile: View {
    var name: String
    var value: Double
    var limit: Double?
    var warns = false

    private var isHigh: Bool { warns || limit.map { value > $0 } ?? false }

    var body: some View {
        VStack(spacing: 2) {
            Text(value, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 17, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(isHigh ? AnyShapeStyle(.orange) : AnyShapeStyle(.primary))
            Text(name)
                .font(.islandDetail)
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.9)
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .background(.controlFill(.control), in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}
