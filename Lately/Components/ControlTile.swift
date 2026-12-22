import SwiftUI

/// The icon toggles the feature when `toggle` is set; the rest of the tile runs `action`.
struct ControlTile: View {
    var title: String
    var subtitle: String
    var symbol: String
    var tint: Color
    var isOn = true
    var toggle: (() -> Void)?
    var action: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: toggle ?? action) {
                Image(systemName: symbol)
                    .font(.title3)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 34, height: 34)
                    .background(isOn ? tint : .white.opacity(0.16), in: .circle)
                    .padding(9)
            }
            .accessibilityLabel("\(title) toggle")
            .accessibilityHidden(toggle == nil)

            Button(action: action) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.headline)
                    Text(subtitle)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .contentTransition(.opacity)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .frame(height: 52)
        .background(.white.opacity(0.1), in: .rect(cornerRadius: 26))
        .buttonStyle(PressableButtonStyle())
    }
}
