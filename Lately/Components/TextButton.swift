import SwiftUI

/// The one main action of a screen is filled with the color of its subject.
struct TextButton: View {
    var title: String
    var isMain = false
    /// The label turns black on it, because these colors are light.
    var color: Color?
    var isWide = false
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.islandTitle)
                .monospacedDigit()
                .fixedSize()
                .foregroundStyle(isMain ? AnyShapeStyle(color == nil ? .white : .black) : AnyShapeStyle(.primary))
                .padding(.horizontal, 16)
                .frame(minWidth: 44, maxWidth: isWide ? .infinity : nil)
                .frame(height: isWide ? 38 : 34)
                .background {
                    if isMain {
                        Capsule().fill((color ?? .accentColor).opacity(isHovered ? 0.85 : 1))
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
