import SwiftUI

/// Shows where the keyboard is, and only while the keyboard is in use. A click never leaves a ring behind.
@Observable
final class KeyboardUse {
    static let shared = KeyboardUse()

    private(set) var isActive = false

    func note(_ event: NSEvent) {
        switch event.type {
        case .keyDown: set(true)
        case .leftMouseDown, .rightMouseDown: set(false)
        default: break
        }
    }

    func end() { set(false) }

    private func set(_ value: Bool) { if isActive != value { isActive = value } }
}

struct FocusRing<Outline: Shape>: View {
    var outline: Outline
    var isFocused: Bool

    var body: some View {
        if isFocused, KeyboardUse.shared.isActive {
            // The gap keeps the ring visible around a button that is white itself.
            outline.stroke(.white.opacity(0.9), lineWidth: 2).padding(-3)
        }
    }
}
