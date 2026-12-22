import Foundation
import IslandCore

/// Resting geometry of the island in one state.
struct IslandLayout: Equatable {
    var width: Double
    var height: Double
    var cornerRadius: Double
    /// How far the shape flares out where it meets the top edge of the screen.
    var flare: Double
    /// Space at the top that the camera housing covers.
    var topInset = 0.0

    static let panelSize = CGSize(width: 600, height: 480)
    static let openWidth = 360.0
    /// The closed island can always be found here, even while it draws next to nothing.
    static let minimumTarget = CGSize(width: 78, height: 23)

    var topWidth: Double { width + flare * 2 }

    static func closed(isQuiet: Bool, notch: NotchGeometry?) -> IslandLayout {
        if let notch {
            let sides = isQuiet ? 0 : NotchGeometry.sideWidth * 2
            return IslandLayout(width: notch.width + sides, height: notch.height, cornerRadius: 11, flare: isQuiet ? 0 : 6)
        }
        if isQuiet { return IslandLayout(width: 56, height: 8, cornerRadius: 4, flare: 4) }
        return IslandLayout(width: minimumTarget.width, height: minimumTarget.height, cornerRadius: 11, flare: 6)
    }

    static func peek(notch: NotchGeometry?) -> IslandLayout {
        let inset = notch?.height ?? 0
        let width = max(260, (notch?.width ?? 0) + NotchGeometry.sideWidth * 2)
        return IslandLayout(width: width, height: 44 + inset, cornerRadius: 20, flare: 10, topInset: inset)
    }

    /// A larger target than the peek, because aiming while dragging is harder.
    static func receiving(notch: NotchGeometry?) -> IslandLayout {
        var layout = peek(notch: notch)
        layout.width = max(layout.width, 280)
        layout.height += 20
        layout.cornerRadius = 22
        return layout
    }

    static func open(contentHeight: Double, notch: NotchGeometry?) -> IslandLayout {
        let inset = notch?.height ?? 0
        return IslandLayout(
            width: openWidth, height: min(contentHeight + inset, panelSize.height - 20),
            cornerRadius: 30, flare: 14, topInset: inset
        )
    }
}
