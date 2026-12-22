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
                        .readableOnGlass()
                        .frame(
                            width: max(layout.width, IslandLayout.minimumTarget.width),
                            height: max(layout.height, IslandLayout.minimumTarget.height)
                        )
                        .transition(.liquid)
                case .announcement, .peek:
                    PeekView(model: model)
                        .modifier(InsideLayout(layout: layout, height: layout.height - layout.topInset, motion: model.motion))
                        .transition(.liquid)
                case .receiving:
                    ReceivingView(shelf: model.shelf)
                        .modifier(InsideLayout(layout: layout, height: layout.height - layout.topInset, motion: model.motion))
                        .transition(.liquid)
                case .open:
                    OpenView(model: model)
                        .modifier(InsideLayout(layout: layout, motion: model.motion))
                        .transition(.liquid)
                }
            }
            if model.phase == .closed, let second = model.second {
                ClosedBubble(model: model, activity: second)
                    .modifier(OnBubble(motion: model.motion))
                    .transition(.opacity.combined(with: .scale(0.5)))
            }
            if model.showsRing, let timer = model.timer.timer {
                TravelingRing(timer: timer, color: model.timer.color, isSmall: model.phase == .closed)
                    .modifier(OnCoverPath(cover: model.motion.ring, motion: model.motion))
                    .allowsHitTesting(false)
                    .id(ObjectIdentifier(model.motion.ring))
                    .transition(CoverTransition(model: model))
            }
            if model.showsCover {
                // One view for all sizes. It grows from the closed island into the player instead of being replaced.
                FlippingCover(cover: model.music.cover)
                    .overlay(alignment: .bottomTrailing) { SourceBadge(icon: model.music.sourceIcon, isShown: model.phase == .open) }
                    .modifier(OnCoverPath(cover: model.motion.cover, motion: model.motion))
                    .allowsHitTesting(false)
                    .id(ObjectIdentifier(model.motion.cover))
                    .transition(CoverTransition(model: model))
            }
        }
        .animation(IslandMotion.morph(isGrowing: model.phase != .closed), value: model.phase)
        .animation(IslandMotion.page, value: model.screen)
        .animation(IslandMotion.contentIn, value: model.activities)
        .animation(IslandMotion.contentIn, value: model.announced)
        .animation(IslandMotion.contentIn, value: ObjectIdentifier(model.motion.cover))
        .animation(IslandMotion.contentIn, value: ObjectIdentifier(model.motion.ring))
        .animation(IslandMotion.contentIn, value: model.showsRing)
    }
}

private struct InsideLayout: ViewModifier {
    var layout: IslandLayout
    var height: Double?
    var motion: FluidMotion

    func body(content: Content) -> some View {
        content
            .readableOnGlass()
            .frame(width: layout.width, height: height.map { CGFloat($0) })
            // Grows and shrinks with the outline, so the moving edge never cuts through it.
            .scaleEffect(min(motion.width.value / layout.width, 1) * motion.pressScale, anchor: .top)
            .padding(.top, layout.gap + layout.topInset)
    }
}

private struct OnBubble: ViewModifier {
    var motion: FluidMotion

    func body(content: Content) -> some View {
        content.offset(x: motion.bubbleCenter)
    }
}

private struct OnCoverPath: ViewModifier {
    var cover: CoverMotion
    var motion: FluidMotion

    func body(content: Content) -> some View {
        content
            .frame(width: cover.size.value, height: cover.size.value)
            // The edge comes closer under a click. The bubble stays where it is.
            .offset(x: cover.center.value * (motion.split.value == 0 ? motion.pressScale : 1), y: max(motion.gap.value, 0) + cover.top.value)
            .scaleEffect(motion.pressScale)
            .opacity(cover.waitsForBubble ? min(max((motion.split.value - 60) / 30, 0), 1) : 1)
    }
}

/// The app that plays, on the corner of the cover. Stands beside the flipping card, so it does not turn with it.
private struct SourceBadge: View {
    var icon: NSImage?
    /// Only faded, never removed. A view that leaves stays where it was while the cover travels on.
    var isShown: Bool

    var body: some View {
        Image(nsImage: icon ?? NSImage())
            .resizable()
            .frame(width: 28, height: 28)
            .shadow(color: .black.opacity(0.5), radius: 3, y: 1)
            .scaleEffect(isShown ? 1 : 0.4)
            .opacity(isShown && icon != nil ? 1 : 0)
            .offset(x: 7, y: 7)
            .animation(isShown ? IslandMotion.contentIn : IslandMotion.contentOut, value: isShown)
            .accessibilityHidden(true)
    }
}

/// Slides with its page, and otherwise fades in place.
private struct CoverTransition: Transition {
    var model: IslandModel

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .blur(radius: phase.isIdentity ? 0 : 6)
            .offset(x: PageTransition.offset(in: phase, model: model))
            .animation(phase == .didDisappear ? IslandMotion.contentOut : IslandMotion.contentIn, value: phase)
    }
}
