import SwiftUI

/// Text gives way while the album cover travels across it, and comes back as soon as the cover has passed.
/// Follows the cover itself and not a clock, so it also fits when a movement turns around halfway.
struct ClearOfCover: ViewModifier {
    var model: IslandModel
    /// Where the text rests, measured from the center of the island.
    var leading: Double
    var trailing: Double
    /// Space between text and cover at which the text is fully there.
    var distance: Double
    /// Set for content that shrinks together with an open island.
    var fullWidth: Double?

    func body(content: Content) -> some View {
        content.opacity(visibility)
    }

    private var visibility: Double {
        guard model.showsCover, !IslandMotion.reduceMotion else { return 1 }
        let motion = model.motion
        let scale = fullWidth.map { min(motion.width.value / $0, 1) } ?? 1
        let half = motion.cover.size.value / 2
        let space = max(motion.cover.center.value - half - trailing * scale, leading * scale - motion.cover.center.value - half)
        let progress = min(max(space / (distance * scale), 0), 1)
        return progress * progress * (3 - 2 * progress)
    }
}
