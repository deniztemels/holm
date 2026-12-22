import SwiftUI

/// Clear glass bends light at the rim while a frosted core keeps the content readable.
struct IslandGlass: View {
    var motion: FluidMotion

    var body: some View {
        let shape = motion.shape

        Color.clear
            .background {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(.black.opacity(0.14))
                    .mask { shape.blur(radius: 7) }
                    .clipShape(shape)
            }
            .glassEffect(.clear, in: shape)
            .accessibilityHidden(true)
    }
}
