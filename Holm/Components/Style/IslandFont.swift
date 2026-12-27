import SwiftUI

/// SF Pro in the few sizes the island needs. Nothing is lighter than medium, so it reads at a glance.
extension Font {
    static let islandHeadline = Font.system(size: 18, weight: .semibold)
    static let islandTitle = Font.system(size: 15, weight: .semibold)
    static let islandBody = Font.system(size: 13, weight: .semibold)
    /// Numbers of the closed island, round like the large ones inside.
    static let islandClock = Font.system(size: ClosedMetrics.clockSize, weight: .semibold, design: .rounded)
    /// The charge of a battery and the words beside it. Not round, like the status bar of an iPhone.
    static let islandCharge = Font.system(size: 14, weight: .semibold)
    static let islandDetail = Font.system(size: 13, weight: .medium)
}
