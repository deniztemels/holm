import SwiftUI

/// A bare symbol that gets its circle under the pointer.
struct GlyphButton: View {
    var title: String
    var symbol: String
    var glyph: Double
    var size: Double
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                // A symbol of several layers stays black if it is first drawn inside of a blurred transition.
                .symbolRenderingMode(.monochrome)
                .font(.system(size: glyph))
                .contentTransition(.symbolEffect(.replace))
                .animation(IslandMotion.control, value: symbol)
                .frame(width: size, height: size)
                .background(.controlFill(isHovered ? .hovered : .clear), in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.15)) { isHovered = hovering } }
        .help(title)
        .keyboardReachable(in: .circle, action: action)
    }
}
