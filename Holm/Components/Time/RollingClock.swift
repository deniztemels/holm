import SwiftUI

/// Digits that roll over like on a Dynamic Island.
struct RollingClock: View {
    var remaining: TimeInterval
    var size: Double

    var body: some View {
        Text(RemainingTime.clock(remaining))
            .font(.system(size: size, weight: .medium, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            // Only a lack of width may shrink the digits.
            .frame(height: size * 1.2)
            .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText(countsDown: true))
            .animation(IslandMotion.reduceMotion ? nil : .easeOut(duration: 0.24), value: Int(remaining.rounded(.up)))
    }
}
