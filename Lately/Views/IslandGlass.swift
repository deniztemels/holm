import SwiftUI

/// The only glass layer in the app. Everything on top of it uses translucent fills.
struct IslandGlass: View {
    var motion: FluidMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.controlActiveState) private var activeState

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
                        if activeState != .key {
                            shape.stroke(.primary.opacity(0.16), lineWidth: 0.5)
                        }
                    }
            }
        }
        .accessibilityHidden(true)
    }
}
