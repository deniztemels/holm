import SwiftUI

/// One of a few choices side by side. The light behind the chosen one glides to the next.
struct ChoiceButton: View {
    var title: String
    var isSelected: Bool
    var color: Color
    var selection: Namespace.ID
    var height = 30.0
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.islandBody)
                .foregroundStyle(isSelected ? color : .islandSecondary)
                .padding(.horizontal, height / 2 - 1)
                .frame(height: height)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(color.opacity(0.22))
                            .matchedGeometryEffect(id: "selection", in: selection)
                    }
                }
                .contentShape(.capsule)
        }
        .buttonStyle(PressableButtonStyle())
        .keyboardReachable(in: .capsule, action: action)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
