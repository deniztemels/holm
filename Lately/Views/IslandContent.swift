import IslandCore
import SwiftUI

struct IslandContent: View {
    var model: IslandModel

    var body: some View {
        let layout = model.layout

        ZStack(alignment: .top) {
            ZStack(alignment: .top) {
                switch model.phase {
                case .closed:
                    ClosedView(model: model)
                        .frame(
                            width: max(layout.width, IslandLayout.minimumTarget.width),
                            height: max(layout.height, IslandLayout.minimumTarget.height)
                        )
                        .transition(.liquid)
                case .announcement, .peek:
                    PeekView(model: model)
                        .modifier(InsideLayout(layout: layout, height: layout.height - layout.topInset))
                        .transition(.liquid)
                case .receiving:
                    ReceivingView(shelf: model.shelf)
                        .modifier(InsideLayout(layout: layout, height: layout.height - layout.topInset))
                        .transition(.liquid)
                case .open:
                    OpenView(model: model)
                        .modifier(InsideLayout(layout: layout))
                        .transition(.liquid)
                }
            }
            if model.phase == .closed, let second = model.second {
                ClosedBubble(model: model, activity: second)
                    .modifier(OnBubble(motion: model.motion))
                    .transition(.opacity.combined(with: .scale(0.5)))
            }
            if model.showsCover || isCoverParked {
                // One view for all sizes. It grows from the closed island into the player instead of being replaced.
                FlippingCover(cover: model.music.cover)
                    .modifier(OnOutline(motion: model.motion))
                    .opacity(isCoverParked ? 0 : 1)
                    .blur(radius: isCoverParked ? 8 : 0)
                    .offset(x: isCoverParked && !IslandMotion.reduceMotion ? -PageTransition.distance : 0)
                    .allowsHitTesting(false)
                    .transition(.opacity.combined(with: .scale(0.7, anchor: .top)))
            }
        }
        .animation(IslandMotion.morph(isGrowing: model.phase != .closed), value: model.phase)
        .animation(IslandMotion.page, value: model.screen)
        .animation(IslandMotion.contentIn, value: model.activities)
        .animation(IslandMotion.contentIn, value: model.announced)
    }

    /// Another page covers the player.
    private var isCoverParked: Bool { model.isOpen && model.showsPlayer && !model.showsCover }
}

private struct InsideLayout: ViewModifier {
    var layout: IslandLayout
    var height: Double?

    func body(content: Content) -> some View {
        content
            .frame(width: layout.width, height: height.map { CGFloat($0) })
            .padding(.top, layout.gap + layout.topInset)
    }
}

private struct OnBubble: ViewModifier {
    var motion: FluidMotion

    func body(content: Content) -> some View {
        content.offset(x: motion.bubbleCenter)
    }
}

/// Carries the cover along with the outline.
private struct OnOutline: ViewModifier {
    var motion: FluidMotion

    func body(content: Content) -> some View {
        let size = motion.coverSize.value
        content
            .frame(width: size, height: size)
            .offset(
                x: (size - motion.width.value) / 2 + motion.coverInset.value,
                y: max(motion.gap.value, 0) + motion.coverTop.value
            )
    }
}
