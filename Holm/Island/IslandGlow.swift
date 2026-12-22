import SwiftUI

/// Light that swells around the island once and goes out again. Felt more than seen.
struct Glow: Equatable {
    var id = UUID()
    var color: Color
    var strength: Double

    static let rise = 0.7
    static let fall = 1.3
    static var duration: Double { rise + fall }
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
                .stroke(glow.color, lineWidth: 5)
                .blur(radius: 10)
                .opacity(brightness * glow.strength)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .task {
                    withAnimation(.easeInOut(duration: Glow.rise)) { brightness = 1 }
                    try? await Task.sleep(for: .seconds(Glow.rise))
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeInOut(duration: Glow.fall)) { brightness = 0 }
                }
        }
    }
}
