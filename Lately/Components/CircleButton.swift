import SwiftUI

/// A filled circle means "on". Buttons that only open a screen stay translucent.
struct CircleButton: View {
    var title: String
    var symbol: String
    var isOn = false
    var size = 36.0
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                // A symbol of several layers stays black if it is first drawn inside of a blurred transition.
                .symbolRenderingMode(.monochrome)
                .font(.system(size: size * 0.4, weight: .medium))
                .foregroundStyle(isOn ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: size, height: size)
                .background(.controlFill(isOn ? .strong : isHovered ? .hovered : .control), in: .circle)
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
        .help(title)
        .keyboardReachable(in: .circle, action: action)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
