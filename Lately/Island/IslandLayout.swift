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
    /// Where an album cover rests.
    var cover: CoverPlace
    /// Where the ring of a running timer rests.
    var ring: CoverPlace

    struct CoverPlace: Equatable {
        var size: Double
        /// Measured from the center of the island, so it does not depend on an edge that moves.
        var center: Double
        /// Measured from the upper edge of the island.
        var top: Double

        init(size: Double, inset: Double, top: Double, in width: Double) {
            self.size = size
            center = inset + size / 2 - width / 2
            self.top = top
        }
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

    static let panelSize = CGSize(width: 640, height: 900)
    /// Width and corners of an expanded Live Activity on the largest iPhone.
    static let openWidth = 408.0
    static let openRadius = 44.0
    static let openPadding = 16.0
    /// The cover stands a little deeper in the corner than the cards.
    static let coverInset = 22.0
    static let cardSpacing = 10.0
    static let openCover = 72.0
    static let closedRing = 15.5
    /// Inside of a card.
    static let ringInset = openPadding + 14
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
            let width = notch.width + sides
            return IslandLayout(
                width: width, height: notch.height, cornerRadius: 14, flare: isQuiet ? 0 : 6,
                cover: CoverPlace(size: 20, inset: (NotchGeometry.sideWidth - 20) / 2, top: (notch.height - 20) / 2, in: width),
                ring: CoverPlace(size: closedRing, inset: (NotchGeometry.sideWidth - closedRing) / 2, top: (notch.height - closedRing) / 2, in: width),
                split: hasSecond ? 1 : 0
            )
        }
        let small = CoverPlace(size: 20, inset: 7, top: 5, in: minimumTarget.width)
        let ring = CoverPlace(size: closedRing, inset: 17 - closedRing / 2, top: 15 - closedRing / 2, in: minimumTarget.width)
        if isQuiet { return IslandLayout(width: 96, height: 18, cornerRadius: 9, flare: 6, cover: small, ring: ring) }
        return IslandLayout(width: minimumTarget.width, height: minimumTarget.height, cornerRadius: 15, flare: 7, cover: small, ring: ring, split: hasSecond ? 1 : 0)
    }

    /// The cover rests in the bubble while something more important has the island.
    var withCoverInBubble: IslandLayout {
        var layout = self
        layout.cover.center = Self.bubbleCenter(width: width, split: split)
        return layout
    }

    var withRingInBubble: IslandLayout {
        var layout = self
        layout.ring.center = Self.bubbleCenter(width: width, split: split)
        return layout
    }

    static func peek(notch: NotchGeometry?) -> IslandLayout {
        floating(width: 300, height: 60, cornerRadius: 30, coverSize: 40, coverInset: 10, notch: notch)
    }

    /// A larger target than the peek, because aiming while dragging is harder.
    static func receiving(notch: NotchGeometry?) -> IslandLayout {
        floating(width: 320, height: 76, cornerRadius: 34, coverSize: 40, coverInset: 10, notch: notch)
    }

    static func open(contentHeight: Double, coverOrigin: CGPoint, ringTop: Double, notch: NotchGeometry?) -> IslandLayout {
        let room = panelSize.height - floatingGap - 20
        return floating(
            width: openWidth, height: min(contentHeight, room - (notch?.height ?? 0)), cornerRadius: openRadius,
            coverSize: openCover, coverInset: coverOrigin.x, coverTop: coverOrigin.y, ringInset: ringInset, ringTop: ringTop, notch: notch
        )
    }

    /// Next to a camera housing the island cannot leave the edge, so it stays attached and grows around it.
    private static func floating(
        width: Double, height: Double, cornerRadius: Double, coverSize: Double, coverInset: Double, coverTop: Double? = nil,
        ringInset: Double? = nil, ringTop: Double? = nil, notch: NotchGeometry?
    ) -> IslandLayout {
        let top = coverTop ?? coverInset
        guard let notch else {
            return IslandLayout(
                width: width, height: height, cornerRadius: cornerRadius, gap: floatingGap,
                cover: CoverPlace(size: coverSize, inset: coverInset, top: top, in: width),
                ring: CoverPlace(size: coverSize, inset: ringInset ?? coverInset, top: ringTop ?? coverInset, in: width)
            )
        }
        let attached = max(width, notch.width + NotchGeometry.sideWidth * 2)
        // The content keeps its own width in the middle of a wider outline.
        return IslandLayout(
            width: attached, height: height + notch.height, cornerRadius: cornerRadius, flare: 12, topInset: notch.height,
            cover: CoverPlace(size: coverSize, inset: coverInset, top: top + notch.height, in: attached),
            ring: CoverPlace(size: coverSize, inset: ringInset ?? coverInset, top: (ringTop ?? coverInset) + notch.height, in: attached)
        )
    }
}
