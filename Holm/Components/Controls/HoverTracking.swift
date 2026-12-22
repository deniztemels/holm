import SwiftUI

extension View {
    /// Notes whether the pointer rests on the view, and lets it ease into the change.
    func tracksHover(_ isHovered: Binding<Bool>, animation: Animation = .easeOut(duration: 0.12)) -> some View {
        onHover { hovering in withAnimation(animation) { isHovered.wrappedValue = hovering } }
    }
}
