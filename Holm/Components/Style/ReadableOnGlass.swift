import SwiftUI

extension View {
    /// A dark halo that keeps light text readable on clear glass, whatever lies behind it. Invisible on black.
    /// Belongs on small pieces: whatever changes inside of one draws all of it again, sixty times a second while it moves.
    func readableOnGlass() -> some View {
        // As one picture. Otherwise the label of a filled button would get a halo of its own.
        compositingGroup()
            .shadow(color: .black.opacity(0.8), radius: 1.5)
            .shadow(color: .black.opacity(0.5), radius: 6)
    }

    /// A smoked pane for text that would otherwise stand on the text of the window behind it.
    func smoked(in shape: some Shape, _ strength: Double = 0.5) -> some View {
        background(.black.opacity(strength), in: shape)
    }
}
