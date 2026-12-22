import SwiftUI

/// A dark pane that carries what belongs together. Its corners follow the corners of the island.
struct Card: ViewModifier {
    static let radius = IslandLayout.openRadius - IslandLayout.openPadding
    static let padding = 14.0

    /// Cards that belong further down arrive a little later.
    var order: Int
    @Environment(\.cardsArrive) private var cardsArrive
    @State private var isVisible = false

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
            // Nothing moves here, because the ring and the cover are measured inside of cards.
            .opacity(isVisible || !cardsArrive ? 1 : 0)
            // No blur either. A symbol of several layers that is first drawn inside of one stays black.
            .onAppear { withAnimation(IslandMotion.contentIn.delay(0.05 + Double(order) * 0.06)) { isVisible = true } }
    }
}

extension EnvironmentValues {
    /// True while the island opens. Between two pages the whole page slides instead.
    @Entry var cardsArrive = false
}

extension View {
    func card(_ order: Int = 0) -> some View { modifier(Card(order: order)) }
}
