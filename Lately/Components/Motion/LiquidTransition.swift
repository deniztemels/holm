import SwiftUI

/// Content condenses out of the glass on the way in and dissolves quickly on the way out.
struct LiquidTransition: Transition {
    /// A tall page needs a little longer, or an empty pane is left to shrink.
    var leaving = IslandMotion.contentOut
    /// Off for what is held by an edge, because scaling would pull it away from there.
    var scales = true

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .blur(radius: phase.isIdentity ? 0 : 10)
            .scaleEffect(!scales ? 1 : phase == .willAppear ? 0.8 : phase == .didDisappear ? 0.9 : 1, anchor: .top)
            .animation(phase == .didDisappear ? leaving : IslandMotion.contentIn.delay(phase.isIdentity ? 0.04 : 0), value: phase)
    }
}

extension Transition where Self == LiquidTransition {
    static var liquid: LiquidTransition { LiquidTransition() }
}
