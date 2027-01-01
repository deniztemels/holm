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
    /// How far the content moves down to clear the camera housing.
    var topInset = 0.0
    /// Where an album cover rests.
    var cover: CoverPlace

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
    var bubble = Bubble.small

    /// The second activity beside the closed island.
    enum Bubble {
        static let small = 36.0
        /// A cover with its waves.
        static let music = 62.0
        /// From the center of the bubble to that of the cover.
        static let coverOffset = 18 - music / 2
        /// The flares of both shapes nearly meet in it, which looks like a drop that just let go.
        static let gap = 16.0

        /// Behind an island that is narrower than itself it would show on both sides, so it only grows on its way out.
        static func width(_ bubble: Double, beside island: Double, split: Double) -> Double {
            min(bubble, island) + max(bubble - island, 0) * split.clamped(to: 0...1)
        }

        /// Measured from the center of the island. It slides out from behind the right end.
        static func center(_ bubble: Double, beside island: Double, split: Double) -> Double {
            let width = width(bubble, beside: island, split: split)
            return island / 2 - width / 2 + (gap + width) * split
        }

        /// How far both move to the left, so the camera has the middle of the gap above it and either side is equally far away.
        static func shift(beside island: Double, split: Double) -> Double { -(island + gap) / 2 * split }
    }

    static let panelSize = CGSize(width: 640, height: 900)
    /// Width and corners of an expanded Live Activity on the largest iPhone.
    static let openWidth = 408.0
    static let openRadius = 44.0
    static let openPadding = 22.0
    static let openCover = 72.0
    static let lyricsCover = 44.0
    static let floatingGap = 8.0
    /// The pointer finds the closed island here, even while it is empty and nothing of it can be seen.
    static let minimumTarget = CGSize(width: 104, height: 30)

    static let tabHeight = 36.0
    /// Between the open island and the tabs below it.
    static let tabGap = 10.0
    static let tabReach = tabGap + tabHeight

    var topRadius: Double { gap > 0 ? cornerRadius : -flare }
    var bottom: Double { gap + height }
    /// Center of the island, measured from the middle of the screen.
    var shift: Double { Bubble.shift(beside: width, split: split) }

    /// Where a click reaches the island. The empty one has no height of its own.
    var target: CGSize {
        height < Self.minimumTarget.height
            ? CGSize(width: max(width, Self.minimumTarget.width), height: Self.minimumTarget.height)
            : CGSize(width: width, height: height)
    }

    /// Without a side there is nothing to say, and the island hides behind the camera housing.
    static func closed(around notch: NotchGeometry, side: Double?) -> IslandLayout {
        let width = notch.width + (side ?? 0) * 2
        let cover = CoverPlace(size: 20, inset: ((side ?? NotchGeometry.sideWidth) - 20) / 2, top: (notch.height - 20) / 2, in: width)
        return IslandLayout(width: width, height: notch.height, cornerRadius: 14, flare: side == nil ? 0 : 6, cover: cover)
    }

    /// Without a width there is nothing to say, and the island draws back into the edge of the screen.
    static func closed(width: Double?, second: Activity.Kind?) -> IslandLayout {
        var cover = CoverPlace(size: 20, inset: ClosedMetrics.leading, top: 5, in: width ?? 96)
        guard let width else { return IslandLayout(width: 96, height: 0, cornerRadius: 9, flare: 6, cover: cover) }
        let bubble = second == .music ? Bubble.music : Bubble.small
        // The cover rests in the bubble while something more important has the island.
        if second == .music { cover.center = Bubble.center(bubble, beside: width, split: 1) + Bubble.coverOffset }
        return IslandLayout(
            width: width, height: minimumTarget.height, cornerRadius: 15, flare: 7, cover: cover, split: second == nil ? 0 : 1, bubble: bubble
        )
    }

    /// Where the cover lies while the island is only this wide. The content scales with the width, and the cover goes along.
    func coverPlace(atWidth current: Double) -> CoverPlace {
        let scale = (current / width).clamped(to: 0...1)
        var place = cover
        place.size *= scale
        place.center *= scale
        place.top = topInset + (cover.top - topInset) * scale
        return place
    }

    static func peek(notch: NotchGeometry?) -> IslandLayout {
        floating(width: 300, height: 60, cornerRadius: 30, coverSize: 40, coverInset: 10, spareTop: 4, notch: notch)
    }

    /// The volume or the brightness while it changes: as low as the closed island, a symbol on the left and a short bar on the right.
    static func level(notch: NotchGeometry?) -> IslandLayout {
        // Neither has a cover. It fades where it was.
        let height = notch?.height ?? 32
        let width = notch.map { $0.width + LevelView.side * 2 } ?? LevelView.width
        return IslandLayout(
            width: width, height: height, cornerRadius: notch == nil ? 16 : 15, flare: notch == nil ? 7 : 6,
            cover: CoverPlace(size: 20, inset: ClosedMetrics.leading, top: (height - 20) / 2, in: width)
        )
    }

    /// Only a battery, for a moment, before the island grows into the quick look. Its corners belong to no other state.
    static func batteryAlone(notch: NotchGeometry?) -> IslandLayout {
        let height = notch?.height ?? 34
        let width = notch.map { $0.width + NotchGeometry.sideWidth * 2 } ?? 96
        // It has no cover either.
        return IslandLayout(
            width: width, height: height, cornerRadius: notch == nil ? 17 : 16.5, flare: notch == nil ? 7 : 6,
            cover: CoverPlace(size: 20, inset: ClosedMetrics.leading, top: (height - 20) / 2, in: width)
        )
    }

    /// A larger target than the peek, because aiming while dragging is harder.
    static func receiving(notch: NotchGeometry?) -> IslandLayout {
        floating(width: 320, height: 76, cornerRadius: 34, coverSize: 40, coverInset: 10, spareTop: 4, notch: notch)
    }

    static func open(contentHeight: Double, coverTop: Double, coverSize: Double = openCover, notch: NotchGeometry?) -> IslandLayout {
        let room = panelSize.height - floatingGap - tabReach - 20
        return floating(
            width: openWidth, height: min(contentHeight, room - (notch?.height ?? 0)), cornerRadius: openRadius,
            coverSize: coverSize, coverInset: openPadding, coverTop: coverTop, spareTop: openPadding - 6, notch: notch
        )
    }

    /// Next to a camera housing the island cannot leave the edge, so it stays attached and grows around it.
    /// The content brings its own room above it, made for the edge of a floating island. Below the housing most of that is spare.
    private static func floating(
        width: Double, height: Double, cornerRadius: Double, coverSize: Double, coverInset: Double, coverTop: Double? = nil,
        spareTop: Double, notch: NotchGeometry?
    ) -> IslandLayout {
        let top = coverTop ?? coverInset
        guard let notch else {
            return IslandLayout(
                width: width, height: height, cornerRadius: cornerRadius, gap: floatingGap,
                cover: CoverPlace(size: coverSize, inset: coverInset, top: top, in: width)
            )
        }
        let attached = max(width, notch.width + NotchGeometry.sideWidth * 2)
        let inset = notch.height - spareTop
        // The content keeps its own width in the middle of a wider outline.
        return IslandLayout(
            width: attached, height: height + inset, cornerRadius: cornerRadius, flare: 12, topInset: inset,
            cover: CoverPlace(size: coverSize, inset: coverInset, top: top + inset, in: attached)
        )
    }
}
