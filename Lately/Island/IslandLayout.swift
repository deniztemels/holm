import Foundation
import IslandCore

/// Resting geometry of the island in one state.
nonisolated struct IslandLayout: Equatable {
    var width: Double
    var height: Double
    var cornerRadius: Double
    /// How far the shape flares out where it meets the top edge of the screen. Nothing once it floats.
    var flare = 0.0
    /// Distance from the top edge. The closed island touches it, the open one floats.
    var gap = 0.0
    /// Space at the top that the camera housing covers.
    var topInset = 0.0
    /// Where an album cover rests, measured from the upper left corner.
    var cover = CoverPlace(size: 20, inset: 7, top: 5)

    struct CoverPlace: Equatable {
        var size: Double
        var inset: Double
        var top: Double
    }

    /// One while a second activity has split off into a bubble of its own, zero while there is none.
    var split = 0.0

    static let bubbleWidth = 36.0
    /// The flares of both shapes nearly meet in it, which looks like a drop that just let go.
    static let bubbleGap = 16.0

    /// Center of the bubble, measured from the center of the island. It slides out from behind the right end.
    static func bubbleCenter(width: Double, split: Double) -> Double {
        width / 2 - bubbleWidth / 2 + (bubbleGap + bubbleWidth) * split
    }

    static let panelSize = CGSize(width: 640, height: 540)
    /// Width and corners of an expanded Live Activity on the largest iPhone.
    static let openWidth = 408.0
    static let openRadius = 44.0
    static let openPadding = 22.0
    static let floatingGap = 8.0
    /// The closed island can always be found here, even while it is empty.
    static let minimumTarget = CGSize(width: 104, height: 30)

    /// Room for the page dots below the content.
    static let pagePadding = 44.0

    var topRadius: Double { gap > 0 ? cornerRadius : -flare }
    var bottom: Double { gap + height }

    static func closed(isQuiet: Bool, hasSecond: Bool = false, notch: NotchGeometry?) -> IslandLayout {
        if let notch {
            let sides = isQuiet ? 0 : NotchGeometry.sideWidth * 2
            return IslandLayout(
                width: notch.width + sides, height: notch.height, cornerRadius: 14, flare: isQuiet ? 0 : 6,
                cover: CoverPlace(size: 20, inset: (NotchGeometry.sideWidth - 20) / 2, top: (notch.height - 20) / 2),
                split: hasSecond ? 1 : 0
            )
        }
        if isQuiet { return IslandLayout(width: 96, height: 18, cornerRadius: 9, flare: 6) }
        return IslandLayout(width: minimumTarget.width, height: minimumTarget.height, cornerRadius: 15, flare: 7, split: hasSecond ? 1 : 0)
    }

    /// The cover rests in the bubble while something more important has the island.
    var withCoverInBubble: IslandLayout {
        var layout = self
        layout.cover.inset = width / 2 + Self.bubbleCenter(width: width, split: split) - cover.size / 2
        return layout
    }

    static func peek(notch: NotchGeometry?) -> IslandLayout {
        floating(width: 300, height: 60, cornerRadius: 30, cover: CoverPlace(size: 40, inset: 10, top: 10), notch: notch)
    }

    /// A larger target than the peek, because aiming while dragging is harder.
    static func receiving(notch: NotchGeometry?) -> IslandLayout {
        floating(width: 320, height: 76, cornerRadius: 34, cover: CoverPlace(size: 40, inset: 10, top: 10), notch: notch)
    }

    static func open(contentHeight: Double, notch: NotchGeometry?) -> IslandLayout {
        let room = panelSize.height - floatingGap - 20
        return floating(
            width: openWidth, height: min(contentHeight, room - (notch?.height ?? 0)), cornerRadius: openRadius,
            cover: CoverPlace(size: 72, inset: openPadding, top: openPadding), notch: notch
        )
    }

    /// Next to a camera housing the island cannot leave the edge, so it stays attached and grows around it.
    private static func floating(width: Double, height: Double, cornerRadius: Double, cover: CoverPlace, notch: NotchGeometry?) -> IslandLayout {
        guard let notch else {
            return IslandLayout(width: width, height: height, cornerRadius: cornerRadius, gap: floatingGap, cover: cover)
        }
        var cover = cover
        cover.top += notch.height
        return IslandLayout(
            width: max(width, notch.width + NotchGeometry.sideWidth * 2), height: height + notch.height,
            cornerRadius: cornerRadius, flare: 12, topInset: notch.height, cover: cover
        )
    }
}
