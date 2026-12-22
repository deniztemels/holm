import IslandCore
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
            if isHighContrast {
                shape.stroke(.white.opacity(0.7), lineWidth: 1)
            } else {
                // Clear glass bends the colors behind it into its edge. This keeps the edge neutral.
                shape.stroke(.black.opacity(isSolid ? 0 : 0.45), lineWidth: 3).clipShape(shape)
                shape.stroke(rim, lineWidth: 0.75)
            }
        }
        .accessibilityHidden(true)
    }

    /// Fades out toward the top. A line along the screen edge would cut the island off from the bezel.
    private var rim: LinearGradient {
        let panel = IslandLayout.panelSize.height
        return LinearGradient(
            colors: [.white.opacity(isSolid ? 0 : 0.03), .white.opacity(isSolid ? 0 : 0.28)],
            startPoint: UnitPoint(x: 0.5, y: motion.gap.value / panel), endPoint: UnitPoint(x: 0.5, y: motion.bottom / panel)
        )
    }

    /// The shape is drawn in a much taller panel, so the stops are measured there.
    private var fade: LinearGradient {
        let panel = IslandLayout.panelSize.height
        let visible = max(motion.height.value - topInset, 1)
        let top = motion.bottom - visible
        let fade = GlassFade(height: visible)
        let steps = 14
        let stops = (0...steps).map { step in
            let position = fade.start + (1 - fade.start) * Double(step) / Double(steps)
            return Gradient.Stop(color: .black.opacity(fade.black(at: position)), location: (top + visible * position) / panel)
        }
        return LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
    }
}
