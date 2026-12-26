import SwiftUI

/// Digits that roll over like on a Dynamic Island. Only the ones that change move.
///
/// The system can do the same with `numericText`, but it blurs every step of it on the processor. Digits as large as these
/// took a sixth of a core for that, all the time a timer was on the screen.
struct RollingClock: View {
    var remaining: TimeInterval
    var size: Double

    var body: some View {
        let clock = RemainingTime.clock(remaining), characters = Array(clock)
        // With hours there is less room for each of them.
        let size = characters.count > 5 ? size * 0.76 : size
        HStack(spacing: 0) {
            // Counted from the end, so the seconds stay the seconds when the hours are gone.
            ForEach(Array(characters.enumerated()), id: \.offset) { index, character in
                ZStack {
                    Text(String(character))
                        .id(character)
                        .transition(.asymmetric(
                            insertion: .offset(y: -size * 0.42).combined(with: .opacity),
                            removal: .offset(y: size * 0.42).combined(with: .opacity)
                        ))
                }
                .id(characters.count - index)
            }
        }
        .font(.system(size: size, weight: .medium, design: .rounded))
        .monospacedDigit()
        .fixedSize()
        .frame(height: self.size * 1.2)
        .animation(IslandMotion.reduceMotion ? nil : .smooth(duration: 0.26), value: clock)
        .accessibilityElement()
        .accessibilityLabel(clock)
    }
}
