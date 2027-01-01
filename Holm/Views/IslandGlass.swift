import IslandCore
import SwiftUI

/// Black at the top like the bezel above it. Closed it stays black, open its lower half is clear glass.
struct IslandGlass: View {
    var motion: FluidMotion
    /// Next to the camera housing the closed island is plain black.
    var isSolid: Bool
    /// Covered by the camera housing, so it does not count for the fade.
    var topInset: Double
    var ground = Ground.clear
    /// Only the open island catches light in its lower edge.
    var isLit = false

    /// A breath of black over all of the glass. It takes the glare out of a white window and is hardly there over a dark one.
    private static let tone = 0.26

    /// How much calm the text on the glass needs. Lies over the breath of black.
    enum Ground {
        /// A few large controls.
        case clear
        /// One large line, or rows with a halo.
        case calm
        /// The lyrics and the plan of a day.
        case reading

        var tone: Double {
            switch self {
            case .clear: 0
            case .calm: 0.26
            case .reading: 0.46
            }
        }

        /// Text has to win over the light in the edge.
        var light: Double {
            switch self {
            case .clear: 0.72
            case .calm: 0.64
            case .reading: 0.55
            }
        }
    }

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        // Drawn again with every step of a movement, so everything is worked out once.
        let shape = motion.shape
        let visibleHeight = max(motion.height.value - topInset, 1)
        let fade = GlassFade(height: visibleHeight)
        let isHighContrast = contrast == .increased

        Group {
            if reduceTransparency || DebugOptions.isOpaque {
                shape.fill(.black)
            } else {
                Color.clear
                    .glassEffect(.clear, in: shape)
                    .overlay { shape.fill(black(fade, over: visibleHeight)) }
                    .overlay {
                        // Only the color takes its time. The outline has a movement of its own.
                        Color.black.opacity(ground.tone)
                            .animation(IslandMotion.contentIn, value: ground)
                            .clipShape(shape)
                    }
                    .overlay {
                        ZStack {
                            if isLit, !isHighContrast {
                                EdgeLight(motion: motion, strength: ground.light)
                                    .transition(.opacity)
                            }
                        }
                        .animation(IslandMotion.contentIn, value: isLit)
                    }
                    .overlay { shape.fill(.black).opacity(isSolid ? 1 : 0) }
            }
        }
        .overlay {
            // Clear glass bends the colors behind it into its edge. On the black island that looked like a colored line.
            shape.stroke(.black.opacity(isSolid || isHighContrast ? 0 : 0.45 * fade.closedness), lineWidth: 3).clipShape(shape)
            shape.stroke(isHighContrast ? AnyShapeStyle(.white.opacity(0.7)) : AnyShapeStyle(rim(fade)), lineWidth: isHighContrast ? 1 : 0.75)
        }
        .opacity(motion.presence)
        // The tabs behind it have to get their clicks.
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Fades out toward the top. A line along the screen edge would cut the island off from the bezel.
    private func rim(_ fade: GlassFade) -> LinearGradient {
        let panel = IslandLayout.panelSize.height
        return LinearGradient(
            colors: [.white.opacity(isSolid ? 0 : 0.03), .white.opacity(isSolid ? 0 : 0.35 - 0.07 * fade.closedness)],
            startPoint: UnitPoint(x: 0.5, y: motion.gap.value / panel), endPoint: UnitPoint(x: 0.5, y: motion.bottom / panel)
        )
    }

    /// The shape is drawn in a much taller panel, so the stops are measured there.
    private func black(_ fade: GlassFade, over visible: Double) -> LinearGradient {
        let panel = IslandLayout.panelSize.height
        let steps = 20
        let tone = Self.tone * (1 - fade.closedness)
        let stops = (0...steps).map { step in
            let position = 0.34 + 0.66 * Double(step) / Double(steps)
            let black = fade.black(at: position)
            return Gradient.Stop(color: .black.opacity(black + (1 - black) * tone), location: (motion.bottom - visible * (1 - position)) / panel)
        }
        return LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
    }
}
