import SwiftUI

/// One continuous shape: solid black on top that melts into Liquid Glass below.
struct IslandBackground: View {
    var layout: IslandLayout

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: layout.cornerRadius)

        Color.clear
            .glassEffect(.regular.tint(.black.opacity(0.4)), in: shape)
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    Color.black
                        .frame(height: layout.blackHeight)
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: 44)
                }
                .frame(height: layout.height, alignment: .top)
                .clipShape(shape)
            }
            .overlay {
                shape.strokeBorder(.white.opacity(0.14), lineWidth: 0.5)
            }
            .accessibilityHidden(true)
    }
}
