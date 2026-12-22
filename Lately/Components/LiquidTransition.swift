import SwiftUI

/// Content condenses out of the glass on the way in and dissolves quickly on the way out.
struct LiquidTransition: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .blur(radius: phase.isIdentity ? 0 : 10)
            .scaleEffect(phase == .willAppear ? 0.8 : phase == .didDisappear ? 0.9 : 1, anchor: .top)
            .animation(phase == .didDisappear ? IslandMotion.contentOut : IslandMotion.contentIn.delay(phase.isIdentity ? 0.04 : 0), value: phase)
    }
}

extension Transition where Self == LiquidTransition {
    static var liquid: LiquidTransition { LiquidTransition() }
}
