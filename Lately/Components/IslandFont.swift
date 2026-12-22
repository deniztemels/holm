import SwiftUI

/// SF Pro in the few sizes the island needs. Nothing is lighter than medium, so it reads at a glance.
extension Font {
    static let islandHeadline = Font.system(size: 18, weight: .semibold)
    static let islandTitle = Font.system(size: 15, weight: .semibold)
    static let islandBody = Font.system(size: 13, weight: .semibold)
    static let islandDetail = Font.system(size: 13, weight: .medium)
}
