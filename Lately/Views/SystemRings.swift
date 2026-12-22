import IslandCore
import SwiftUI

struct SystemRings: View {
    var store: SystemStore

    var body: some View {
        HStack(spacing: 8) {
            MetricTile(name: "CPU", color: .islandShelf, value: store.reading.processor, limit: SystemReading.processorLimit)
            MetricTile(name: "Memory", color: .islandAgent, value: store.reading.memory)
            MetricTile(name: "Disk", color: .islandSound, value: store.reading.disk, limit: SystemReading.diskLimit)
            if let battery = store.battery {
                MetricTile(name: battery.isPluggedIn ? "Charging" : "Battery", color: .islandBreak, value: battery.level, warns: !battery.activities.isEmpty)
            }
        }
        .onAppear { store.beginWatching() }
        .onDisappear { store.endWatching() }
    }
}

private struct MetricTile: View {
    var name: String
    var color: Color
    var value: Double
    var limit: Double?
    var warns = false

    private var isHigh: Bool { warns || limit.map { value > $0 } ?? false }

    var body: some View {
        VStack(spacing: 5) {
            ProgressRing(value: value, color: isHigh ? .red : color, lineWidth: 6)
                .frame(width: 62, height: 62)
                .background(.black.opacity(0.5), in: .circle)
                .overlay {
                    Text(value, format: .percent.precision(.fractionLength(0)))
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: value))
                        .animation(IslandMotion.control, value: value)
                }
            Text(name)
                .font(.islandDetail)
                .foregroundStyle(isHigh ? AnyShapeStyle(.red) : AnyShapeStyle(Color.islandSecondary))
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .smoked(in: .capsule)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.9)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
