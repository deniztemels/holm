import IslandCore
import SwiftUI

/// Pages slide past each other in the direction of travel.
struct PageTransition: Transition {
    private static let distance = 70.0

    /// Asked at the time of the move. A page on its way out would otherwise remember the previous direction.
    var model: IslandModel

    func body(content: Content, phase: TransitionPhase) -> some View {
        // Under two fingers a page is simply there, beside the other one.
        let isInPlace = phase.isIdentity || model.isSwiping
        content
            .opacity(isInPlace ? 1 : 0)
            .blur(radius: isInPlace ? 0 : 8)
            .offset(x: Self.offset(in: phase, model: model))
            .animation(phase == .didDisappear ? .easeOut(duration: 0.16) : IslandMotion.page, value: phase)
    }

    /// Where a page lies while two fingers move the pages. Zero for the current one at rest.
    static func position(of page: IslandScreen, in model: IslandModel) -> Double {
        // Read before anything else. A page that came with a click would otherwise never hear of the fingers,
        // and stay where it is while its neighbor slides across it.
        let offset = model.motion.page.value
        // A click has its own movement. The page that leaves would otherwise also run off to its place in the row.
        guard !model.isTurningPage else { return 0 }
        guard let index = model.pages.firstIndex(of: page), let current = model.pages.firstIndex(of: model.screen) else { return 0 }
        return Double(index - current) * IslandLayout.openWidth + offset
    }

    /// Fades toward the side. A tall page would otherwise be cut off hard while the island is still low.
    static func opacity(at position: Double) -> Double {
        smoothstep((1 - abs(position) / IslandLayout.openWidth) * 1.25)
    }

    static func offset(in phase: TransitionPhase, model: IslandModel) -> Double {
        guard phase != .identity, model.isTurningPage, !IslandMotion.reduceMotion else { return 0 }
        let side = phase == .willAppear ? 1.0 : -1
        return side * (model.movesForward ? distance : -distance)
    }
}

/// Moves a page with the fingers without evaluating the page itself again.
struct OnPagePath: ViewModifier {
    var page: IslandScreen
    var model: IslandModel

    func body(content: Content) -> some View {
        let position = PageTransition.position(of: page, in: model)
        content
            .opacity(PageTransition.opacity(at: position))
            .offset(x: position)
    }
}
