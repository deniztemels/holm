import SwiftUI

/// The accent color is reserved for the one main action of a screen.
struct TextButton: View {
    var title: String
    var isMain = false
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.islandTitle)
                .monospacedDigit()
                .foregroundStyle(isMain ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .padding(.horizontal, 14)
                .frame(minWidth: 44)
                .frame(height: 30)
                .background {
                    if isMain {
                        Capsule().fill(.tint.opacity(isHovered ? 0.85 : 1))
                    } else {
                        Capsule().fill(.controlFill(isHovered ? .hovered : .control))
                    }
                }
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
        .keyboardReachable(in: .capsule, action: action)
    }
}
