import IslandCore
import SwiftUI

/// A battery as wide as it is told, filled as far as it is charged.
struct BatteryGlyph: View {
    var level: Double
    var color: Color
    var width: Double

    var body: some View {
        let height = width * 0.5, radius = height * 0.32
        HStack(spacing: width * 0.04) {
            RoundedRectangle(cornerRadius: radius)
                .fill(color.opacity(0.35))
                .overlay(alignment: .leading) {
                    // A few percent must still be seen.
                    Rectangle()
                        .fill(color)
                        .frame(width: level <= 0 ? 0 : max(width * level.clamped(to: 0...1), width * 0.12))
                }
                .clipShape(.rect(cornerRadius: radius))
                .frame(width: width, height: height)
            Capsule()
                .fill(color.opacity(0.5))
                .frame(width: width * 0.06, height: height * 0.4)
        }
        .accessibilityHidden(true)
    }
}
