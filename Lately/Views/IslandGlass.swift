import SwiftUI

/// The only glass layer in the app. Everything on top of it uses translucent fills.
struct IslandGlass: View {
    var motion: FluidMotion
    /// Next to the camera housing the closed island is plain black.
    var isSolid: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.controlActiveState) private var activeState
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = motion.shape

        Group {
            if reduceTransparency || DebugOptions.isOpaque {
                shape
                    .fill(Color(nsColor: .windowBackgroundColor))
                    .stroke(Color(nsColor: .separatorColor))
            } else {
                Color.clear
                    .glassEffect(.regular, in: shape)
                    .overlay {
                        // Glass drops its rim and shadow while the panel is not key, which is most of the time.
                        // Without a hairline the island would vanish over a light menu bar.
                        if contrast == .increased {
                            shape.stroke(.primary.opacity(0.7), lineWidth: 1)
                        } else if activeState != .key {
                            shape.stroke(.primary.opacity(0.16), lineWidth: 0.5)
                        }
                    }
            }
        }
        // Existing glass keeps its old tone when the system switches between light and dark.
        .id(colorScheme)
        .overlay { shape.fill(.black).opacity(isSolid ? 1 : 0) }
        .accessibilityHidden(true)
    }
}
