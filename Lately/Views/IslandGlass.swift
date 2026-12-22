import IslandCore
import SwiftUI

/// Black at the top like the bezel above it. Closed it stays black, open its lower half is clear glass.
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
            // Clear glass bends the colors behind it into its edge. On the black island that looked like a colored line.
            shape.stroke(.black.opacity(isSolid || isHighContrast ? 0 : 0.45 * glassFade.closedness), lineWidth: 3).clipShape(shape)
            shape.stroke(isHighContrast ? AnyShapeStyle(.white.opacity(0.7)) : AnyShapeStyle(rim), lineWidth: isHighContrast ? 1 : 0.75)
        }
        .accessibilityHidden(true)
    }

    /// Fades out toward the top. A line along the screen edge would cut the island off from the bezel.
    private var rim: LinearGradient {
        let panel = IslandLayout.panelSize.height
        return LinearGradient(
            colors: [.white.opacity(isSolid ? 0 : 0.03), .white.opacity(isSolid ? 0 : 0.35 - 0.07 * glassFade.closedness)],
            startPoint: UnitPoint(x: 0.5, y: motion.gap.value / panel), endPoint: UnitPoint(x: 0.5, y: motion.bottom / panel)
        )
    }

    private var visibleHeight: Double { max(motion.height.value - topInset, 1) }
    private var glassFade: GlassFade { GlassFade(height: visibleHeight) }

    /// The shape is drawn in a much taller panel, so the stops are measured there.
    private var fade: LinearGradient {
        let panel = IslandLayout.panelSize.height
        let visible = visibleHeight
        let fade = glassFade
        let steps = 20
        let stops = (0...steps).map { step in
            let position = 0.34 + 0.66 * Double(step) / Double(steps)
            return Gradient.Stop(color: .black.opacity(fade.black(at: position)), location: (motion.bottom - visible * (1 - position)) / panel)
        }
        return LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
    }
}
