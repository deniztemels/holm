import SwiftUI

/// Makes a button reachable with Tab and the arrow keys even when Keyboard Navigation is off in System Settings.
/// The island is a keyboard surface of its own, so it cannot depend on that setting.
struct KeyboardReachable<Outline: Shape>: ViewModifier {
    var outline: Outline
    var action: () -> Void
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        content
            .overlay {
                // The gap keeps the ring visible around a button that has the accent color itself.
                if isFocused { outline.stroke(.tint, lineWidth: 2).padding(-3) }
            }
            .focusable(!NSApp.isFullKeyboardAccessEnabled, interactions: [.activate, .edit])
            .focused($isFocused)
            .focusEffectDisabled()
            .onKeyPress(keys: [.return, .space]) { _ in
                action()
                return .handled
            }
    }
}

extension View {
    func keyboardReachable(in outline: some Shape, action: @escaping () -> Void) -> some View {
        modifier(KeyboardReachable(outline: outline, action: action))
    }
}
