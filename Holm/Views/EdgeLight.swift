import SwiftUI

/// A breath of color where light bends in the lower edge of the open island. It rises a little and has no beginning and no end.
/// A finished picture that never moves by itself, so it costs nothing.
struct EdgeLight: View {
    var motion: FluidMotion
    /// Text on the glass has to win.
    var strength: Double

    private static let height = 120.0

    var body: some View {
        Image(.edgeLight)
            .opacity(strength)
            .animation(IslandMotion.contentIn, value: strength)
            .modifier(OnLowerEdge(motion: motion))
    }

    /// Only this part follows the moving edge.
    private struct OnLowerEdge: ViewModifier {
        var motion: FluidMotion

        func body(content: Content) -> some View {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .offset(y: motion.bottom - EdgeLight.height)
                .clipShape(motion.shape)
        }
    }
}
