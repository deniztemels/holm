import SwiftUI

struct CircleButton: View {
    var title: String
    var symbol: String
    var isOn = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(isOn ? .black : .white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 36, height: 36)
                .background(.white.opacity(isOn ? 0.92 : 0.16), in: .circle)
        }
        .buttonStyle(PressableButtonStyle())
        .help(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
