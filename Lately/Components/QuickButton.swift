import SwiftUI

/// Opens a screen. Never filled, because it is not a switch.
struct QuickButton: View {
    var title: String
    var symbol: String
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .medium))
                    .frame(height: 18)
                Text(title)
                    .font(.islandDetail)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(.controlFill(isHovered ? .hovered : .control), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
        .keyboardReachable(in: .rect(cornerRadius: 16), action: action)
    }
}
