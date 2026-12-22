import SwiftUI

/// Light that swells around the island a few times and then goes out.
struct Glow: Equatable {
    var id = UUID()
    var color: Color
    var strength: Double
    var beats = 1

    static let beat = 1.3
    var duration: Double { Double(beats) * Self.beat }
}

struct IslandGlow: View {
    var motion: FluidMotion
    var glow: Glow?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        // Taken out of the view tree afterwards, because a blurred outline would be drawn again with every movement.
        if let glow, !reduceTransparency, contrast != .increased, !DebugOptions.isOpaque {
            Pulse(motion: motion, glow: glow)
                .id(glow.id)
        }
    }

    private struct Pulse: View {
        var motion: FluidMotion
        var glow: Glow
        @State private var brightness = 0.0

        var body: some View {
            motion.shape
                .stroke(glow.color, lineWidth: 7)
                .blur(radius: 9)
                .opacity(brightness * glow.strength)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .task {
                    // One slow swell is enough where motion is unwelcome.
                    for _ in 0..<(IslandMotion.reduceMotion ? 1 : glow.beats) {
                        withAnimation(.easeOut(duration: 0.4)) { brightness = 1 }
                        try? await Task.sleep(for: .seconds(0.5))
                        withAnimation(.easeInOut(duration: 0.75)) { brightness = 0 }
                        try? await Task.sleep(for: .seconds(Glow.beat - 0.5))
                        guard !Task.isCancelled else { return }
                    }
                }
        }
    }
}
