import SwiftUI

extension View {
    /// A dark halo that keeps light text readable on clear glass, whatever lies behind it. Invisible on black.
    func readableOnGlass() -> some View {
        // As one picture. Otherwise the label of a filled button would get a halo of its own.
        compositingGroup()
            .shadow(color: .black.opacity(0.6), radius: 1.5)
            .shadow(color: .black.opacity(0.4), radius: 6)
    }

    /// A smoked pane for text that would otherwise stand on the text of the window behind it.
    func smoked(in shape: some Shape) -> some View {
        background(.black.opacity(0.5), in: shape)
    }
}
