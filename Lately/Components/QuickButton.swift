import SwiftUI

/// Opens a screen. Never filled, because it is not a switch.
struct QuickButton: View {
    var title: String
    var symbol: String
    var color: Color
    var action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(color)
                    .frame(height: 24)
                Text(title)
                    .font(.islandDetail)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 76)
            .background(color.opacity(isHovered ? 0.32 : 0.2), in: .rect(cornerRadius: 22))
        }
        .buttonStyle(PressableButtonStyle())
        .onHover { hovering in withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering } }
        .keyboardReachable(in: .rect(cornerRadius: 24), action: action)
    }
}
