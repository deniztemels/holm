import IslandCore
import SwiftUI

/// The battery large and the rest as quiet lines. Color means that something charges or needs a look.
struct SystemCards: View {
    var store: SystemStore
    var order = 0

    var body: some View {
        HStack(spacing: 10) {
            if let battery = store.battery {
                BatteryCard(battery: battery, order: order)
            }
            MacCard(store: store, order: order + 1)
        }
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { store.beginWatching() }
        .onDisappear { store.endWatching() }
    }
}

private struct BatteryCard: View {
    var battery: BatteryState
    var order: Int

    private var isFull: Bool { battery.level > 0.995 }
    private var isLow: Bool { !battery.activities.isEmpty }
    private var color: Color { isLow ? .red : battery.isPluggedIn ? .islandBreak : .white }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Text(isLow ? "Battery is low" : !battery.isPluggedIn ? "Battery" : isFull ? "Fully charged" : "Plugged in")
                if battery.isPluggedIn {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(color)
                }
            }
            .font(.islandDetail)
            .foregroundStyle(Color.islandSecondary)
            Text(battery.level, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 32, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(value: battery.level))
                .animation(IslandMotion.control, value: battery.level)
            Spacer(minLength: 8)
            BatteryBar(level: battery.level, color: color, breathes: battery.isPluggedIn && !isFull)
        }
        .lineLimit(1)
        .card(order)
        .accessibilityElement(children: .combine)
    }
}

/// Shaped like the battery in the menu bar.
private struct BatteryBar: View {
    var level: Double
    var color: Color
    var breathes: Bool
    @State private var width = 1.0

    var body: some View {
        HStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(.white.opacity(0.3), lineWidth: 1.25)
                .overlay(alignment: .leading) {
                    fill
                        .frame(width: max((width - 6) * min(max(level, 0), 1), 8))
                        .padding(3)
                }
                .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
            Capsule()
                .fill(.white.opacity(0.3))
                .frame(width: 3, height: 8)
        }
        .frame(height: 24)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var fill: some View {
        let shape = RoundedRectangle(cornerRadius: 5.5, style: .continuous).fill(color)
        if breathes, !IslandMotion.reduceMotion {
            shape.phaseAnimator([1, 0.6]) { $0.opacity($1) } animation: { _ in .easeInOut(duration: 1.4) }
        } else {
            shape
        }
    }
}

private struct MacCard: View {
    var store: SystemStore
    var order: Int

    var body: some View {
        let reading = store.reading
        VStack(alignment: .leading, spacing: 9) {
            row("Processor", isHigh: reading.processor > SystemReading.processorLimit) {
                Sparkline(values: store.processorHistory, color: reading.processor > SystemReading.processorLimit ? .red : .white)
                    .frame(width: 34, height: 16)
                Text(reading.processor, format: .percent.precision(.fractionLength(0)))
                    .contentTransition(.numericText(value: reading.processor))
                    .frame(minWidth: 34, alignment: .trailing)
            }
            row("Memory", isHigh: false) {
                Text(reading.memory, format: .percent.precision(.fractionLength(0)))
                    .contentTransition(.numericText(value: reading.memory))
            }
            row("Disk", isHigh: reading.disk > SystemReading.diskLimit) {
                if let free = store.diskFree {
                    Text("\(free.formatted(.byteCount(style: .file, allowedUnits: [.gb, .tb], spellsOutZero: false))) free")
                } else {
                    Text(reading.disk, format: .percent.precision(.fractionLength(0)))
                }
            }
        }
        .animation(IslandMotion.control, value: reading)
        .frame(maxHeight: .infinity)
        .card(order)
    }

    private func row(_ name: String, isHigh: Bool, @ViewBuilder value: () -> some View) -> some View {
        HStack(spacing: 6) {
            Text(name)
                .foregroundStyle(Color.islandSecondary)
            Spacer(minLength: 0)
            value()
                .monospacedDigit()
                .fontWeight(.semibold)
                .foregroundStyle(isHigh ? .red : .white)
        }
        .font(.islandDetail)
        .lineLimit(1)
        .frame(height: 20)
        .accessibilityElement(children: .combine)
    }
}
