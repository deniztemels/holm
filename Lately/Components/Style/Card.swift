import SwiftUI

/// A dark pane that carries what belongs together. Its corners follow the corners of the island.
struct Card: ViewModifier {
    static let radius = 28.0
    static let spacing = 10.0
    /// Cards reach a little further out than plain content, so their corners follow the island.
    static let outset = 6.0
    static let padding = 14.0

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        content
            .padding(Self.padding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            // Enough black to read on, and thin enough to feel the window behind it.
            .background(Color(white: 0.13).opacity(0.8), in: shape)
            .overlay {
                shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.1), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom), lineWidth: 0.75)
            }
    }
}

extension View {
    func card() -> some View { modifier(Card()) }
}
