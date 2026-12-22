import SwiftUI

struct RingGauge: View {
    var metric: SystemMetric
    @State private var progress = 0.0

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.16), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(metric.tint, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(metric.value * 100, format: .number.precision(.fractionLength(0)))
                    .font(.headline)
                    .monospacedDigit()
            }
            .frame(width: 44, height: 44)
            Text(metric.name)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metric.name)
        .accessibilityValue(Text(metric.value, format: .percent))
        .task { fill() }
    }

    private func fill() {
        withAnimation(IslandMotion.morph.delay(0.12)) { progress = metric.value }
    }
}
