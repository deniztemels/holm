import SwiftUI

/// Keeps content inside the moving outline without re-evaluating the content itself.
struct FluidClip: ViewModifier {
    var motion: FluidMotion

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .clipShape(motion.shape)
    }
}
