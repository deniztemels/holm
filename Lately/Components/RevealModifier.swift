import SwiftUI

/// Brings rows in one after another, following the drop downward.
struct RevealModifier: ViewModifier {
    var order: Int
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible || IslandMotion.reduceMotion ? 0 : -14)
            .onAppear(perform: reveal)
    }

    private func reveal() {
        withAnimation(IslandMotion.contentIn.delay(Double(order) * 0.045)) { isVisible = true }
    }
}

extension View {
    func reveal(_ order: Int) -> some View {
        modifier(RevealModifier(order: order))
    }
}
