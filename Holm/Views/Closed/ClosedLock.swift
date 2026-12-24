import SwiftUI

/// The lock that opens for a moment after the Mac was unlocked, as on an iPhone.
struct ClosedLock: View {
    var isOpen: Bool

    var body: some View {
        Image(systemName: isOpen ? "lock.open.fill" : "lock.fill")
            .symbolRenderingMode(.monochrome)
            .font(.system(size: 14, weight: .semibold))
            .contentTransition(IslandMotion.reduceMotion ? .identity : .symbolEffect(.replace.magic(fallback: .replace)))
            .animation(IslandMotion.control, value: isOpen)
            .frame(width: ClosedMetrics.symbol, height: ClosedMetrics.symbol)
            .accessibilityLabel(isOpen ? "Unlocked" : "Locked")
    }
}
