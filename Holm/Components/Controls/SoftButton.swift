import SwiftUI

/// A dark pill in the color of its subject with a label in the same color, as in the Live Activities of an iPhone.
struct SoftButton: View {
    var title: String
    var color: Color
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.islandTitle)
                .fixedSize()
                .foregroundStyle(color)
                .padding(.horizontal, 18)
                .frame(height: 38)
                .background(color.opacity(isHovered ? 0.36 : 0.26), in: .capsule)
                // The color alone would let a light window shine through.
                .background(.black.opacity(0.6), in: .capsule)
        }
        .buttonStyle(PressableButtonStyle())
        .tracksHover($isHovered)
        .keyboardReachable(in: .capsule, action: action)
    }
}
