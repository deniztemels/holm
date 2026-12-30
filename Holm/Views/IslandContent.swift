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
                        .frame(width: layout.target.width, height: layout.target.height)
                        .transition(.liquid)
                case .announcement where model.shownLevel != nil, .peek where model.shownLevel != nil:
                    LevelView(model: model)
                        .readableOnGlass()
                        .modifier(InsideLayout(layout: layout, height: layout.height, motion: model.motion))
                        .transition(.liquid)
                case .announcement where model.isBatteryAlone:
                    EmptyView()
                case .announcement, .peek:
                    PeekView(model: model)
                        .readableOnGlass()
                        .modifier(InsideLayout(layout: layout, height: layout.height - layout.topInset, motion: model.motion))
                        .transition(.liquid)
                case .receiving:
                    ReceivingView(shelf: model.shelf)
                        .readableOnGlass()
                        .modifier(InsideLayout(layout: layout, height: layout.height - layout.topInset, motion: model.motion))
                        .transition(.liquid)
                case .open:
                    OpenView(model: model)
                        .modifier(InsideLayout(layout: layout, motion: model.motion))
                        .transition(LiquidTransition(leaving: .easeOut(duration: 0.15)))
                }
            }
            if model.phase == .closed, model.lock == nil, model.notch == nil, let second = model.second {
                ClosedBubble(model: model, activity: second)
                    .modifier(OnBubble(motion: model.motion))
                    .transition(.opacity.combined(with: .scale(0.5)))
            }
            if model.showsBattery, let activity = model.focus, let level = activity.progress {
                TravellingBattery(activity: activity, level: level, isAlone: model.isBatteryAlone, motion: model.motion, notch: model.notch)
                    .allowsHitTesting(false)
                    .id(activity.id)
                    .transition(.liquid)
            }
            if model.showsCover {
                // One view for all sizes. It grows from the closed island into the player instead of being replaced.
                FlippingCover(cover: model.music.cover)
                    .overlay(alignment: .bottomTrailing) { SourceBadge(icon: model.music.sourceIcon, isShown: model.phase == .open) }
                    .modifier(OnCoverPath(cover: model.motion.cover, motion: model.motion, model: model))
                    .allowsHitTesting(false)
                    .id(ObjectIdentifier(model.motion.cover))
                    .transition(CoverTransition(model: model))
            }
        }
        .animation(IslandMotion.morph(isGrowing: model.phase != .closed), value: model.phase)
        .animation(IslandMotion.page, value: model.screen)
        .animation(IslandMotion.contentIn, value: model.activities)
        .animation(IslandMotion.contentIn, value: model.announced)
        .animation(IslandMotion.contentIn, value: model.lock == nil)
        .animation(IslandMotion.contentIn, value: model.shownLevel == nil)
        .animation(IslandMotion.contentIn, value: model.isBatteryAlone)
        .animation(IslandMotion.contentIn, value: ObjectIdentifier(model.motion.cover))
    }
}

private struct InsideLayout: ViewModifier {
    var layout: IslandLayout
    var height: Double?
    var motion: FluidMotion

    func body(content: Content) -> some View {
        content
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
    var model: IslandModel

    func body(content: Content) -> some View {
        content
            .frame(width: cover.size.value, height: cover.size.value)
            // The edge comes closer under a click. The bubble stays where it is.
            .offset(x: cover.center.value * (motion.split.value == 0 ? motion.pressScale : 1) + besidePage, y: max(motion.gap.value, 0) + cover.top.value)
            .scaleEffect(motion.pressScale)
            .opacity(cover.waitsForBubble ? ((motion.split.value - 60) / 30).clamped(to: 0...1) : model.isOpen ? PageTransition.opacity(at: besidePage) : 1)
    }

    /// The cover stands above all pages, but it belongs to the first one.
    private var besidePage: Double { model.isOpen ? PageTransition.position(of: .home, in: model) : motion.page.value }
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
        let isInPlace = phase.isIdentity || model.isSwiping
        content
            .opacity(isInPlace ? 1 : 0)
            .blur(radius: isInPlace ? 0 : 6)
            .offset(x: PageTransition.offset(in: phase, model: model))
            .animation(phase == .didDisappear ? IslandMotion.contentOut : IslandMotion.contentIn, value: phase)
    }
}
