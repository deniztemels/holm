import SwiftUI

/// Black at the top like the bezel above it, clear glass in the lower half.
struct IslandGlass: View {
    var motion: FluidMotion
    /// Next to the camera housing the closed island is plain black.
    var isSolid: Bool
    /// Covered by the camera housing, so it does not count for the fade.
    var topInset: Double

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = motion.shape
        let isHighContrast = contrast == .increased

        Group {
            if reduceTransparency || DebugOptions.isOpaque {
                shape.fill(.black)
            } else {
                Color.clear
                    .glassEffect(.clear, in: shape)
                    .overlay { shape.fill(fade) }
                    .overlay { shape.fill(.black).opacity(isSolid ? 1 : 0) }
            }
        }
        .overlay {
            shape.stroke(isHighContrast ? AnyShapeStyle(.white.opacity(0.7)) : AnyShapeStyle(rim), lineWidth: isHighContrast ? 1 : 0.75)
        }
        .accessibilityHidden(true)
    }

    /// Fades out toward the top. A line along the screen edge would cut the island off from the bezel.
    private var rim: LinearGradient {
        let panel = IslandLayout.panelSize.height
        return LinearGradient(
            colors: [.white.opacity(isSolid ? 0 : 0.03), .white.opacity(isSolid ? 0 : 0.35)],
            startPoint: UnitPoint(x: 0.5, y: motion.gap.value / panel), endPoint: UnitPoint(x: 0.5, y: motion.bottom / panel)
        )
    }

    /// Solid down to the middle and gone before the lower edge. The shape is drawn in a much taller panel.
    /// A low island has its only line of text in the middle, so the black reaches a little further there.
    private var fade: LinearGradient {
        let panel = IslandLayout.panelSize.height
        let visible = max(motion.height.value - topInset, 0)
        let lowness = min(max((140 - visible) / 60, 0), 1)
        let length = visible * (0.4 - 0.06 * lowness)
        let start = motion.bottom - visible * (0.62 - 0.17 * lowness)
        let steps = 8
        let stops = (0...steps).map { step in
            let progress = Double(step) / Double(steps)
            // Smoothstep hides where the fade begins and ends.
            let eased = progress * progress * (3 - 2 * progress)
            return Gradient.Stop(color: .black.opacity(1 - eased), location: (start + length * progress) / panel)
        }
        return LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
    }
}
