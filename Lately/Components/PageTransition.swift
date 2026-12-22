import SwiftUI

/// Pages slide past each other in the direction of travel.
struct PageTransition: Transition {
    private static let distance = 70.0

    /// Asked at the time of the move. A page on its way out would otherwise remember the previous direction.
    var model: IslandModel

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .blur(radius: phase.isIdentity ? 0 : 8)
            .offset(x: Self.offset(in: phase, model: model))
            .animation(phase == .didDisappear ? .easeOut(duration: 0.16) : IslandMotion.page, value: phase)
    }

    static func offset(in phase: TransitionPhase, model: IslandModel) -> Double {
        guard phase != .identity, model.isTurningPage, !IslandMotion.reduceMotion else { return 0 }
        let side = phase == .willAppear ? 1.0 : -1
        return side * (model.movesForward ? distance : -distance)
    }
}
