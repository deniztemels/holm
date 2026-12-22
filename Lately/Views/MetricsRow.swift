import SwiftUI

struct MetricsRow: View {
    var body: some View {
        HStack(spacing: 0) {
            ForEach(MockData.metrics) { metric in
                VStack(spacing: 1) {
                    Text(metric.value * 100, format: .number.precision(.fractionLength(0)))
                        .font(.system(size: 15, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(metric.tint)
                    Text(metric.name)
                        .font(.islandDetail)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(metric.name)
                .accessibilityValue(Text(metric.value, format: .percent))
            }
        }
    }
}
