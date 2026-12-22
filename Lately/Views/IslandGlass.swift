import SwiftUI

/// Black at the top like the bezel above it, glass at the bottom.
struct IslandGlass: View {
    /// Black that stays at the lower edge, so white symbols survive a white window behind the glass.
    private static let floor = 0.26

    var motion: FluidMotion
    /// Next to the camera housing the closed island is plain black.
    var isSolid: Bool
    /// Covered by the camera housing, so it does not count for the fade.
    var topInset: Double
    /// Color of the lower rim, taken from the album cover.
    var tint: NSColor?

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = motion.shape
        let isHighContrast = contrast == .increased

        Group {
            if reduceTransparency || DebugOptions.isOpaque {
                shape.fill(.black)
            } else {
                // The tint keeps white symbols readable when the glass turns light over a white window.
                Color.clear
                    .glassEffect(.regular.tint(.black.opacity(0.22)), in: shape)
                    .overlay { shape.fill(fade) }
                    .overlay { shape.fill(.black).opacity(isSolid ? 1 : 0) }
            }
        }
        .overlay {
            // The system draws a rim of its own only while the panel is key, which is rarely.
            shape.stroke(isHighContrast ? AnyShapeStyle(.white.opacity(0.7)) : AnyShapeStyle(rim), lineWidth: isHighContrast ? 1 : 0.75)
        }
        .accessibilityHidden(true)
    }

    /// Fades out toward the top. A line along the screen edge would cut the island off from the bezel.
    private var rim: LinearGradient {
        let panel = IslandLayout.panelSize.height
        let color = tint.map { Color(nsColor: $0) } ?? .white
        return LinearGradient(
            colors: [color.opacity(isSolid ? 0 : 0.03), color.opacity(isSolid ? 0 : tint == nil ? 0.3 : 0.6)],
            startPoint: UnitPoint(x: 0.5, y: motion.gap.value / panel), endPoint: UnitPoint(x: 0.5, y: motion.bottom / panel)
        )
    }

    /// Measured in points from the lower edge, because the shape is drawn in a much taller panel.
    private var fade: LinearGradient {
        let panel = IslandLayout.panelSize.height
        let length = min(max(motion.height.value - topInset, 0) * 0.38, 100)
        let start = motion.bottom - length
        let steps = 8
        let stops = (0...steps).map { step in
            let progress = Double(step) / Double(steps)
            // Smoothstep hides where the fade begins and ends.
            let eased = progress * progress * (3 - 2 * progress)
            return Gradient.Stop(color: .black.opacity(1 - (1 - Self.floor) * eased), location: (start + length * progress) / panel)
        }
        return LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
    }
}
