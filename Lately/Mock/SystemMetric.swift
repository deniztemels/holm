import SwiftUI

struct SystemMetric: Identifiable {
    var name: String
    var symbol: String
    var value: Double
    var warnsWhenHigh = true

    var id: String { name }

    /// Color only appears when a value needs attention.
    var tint: Color {
        if warnsWhenHigh {
            value > 0.95 ? .red : value > 0.85 ? .orange : .primary
        } else {
            value < 0.1 ? .red : value < 0.2 ? .orange : .primary
        }
    }
}
