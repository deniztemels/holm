import AppKit

/// Floats above the menu bar and accepts input without activating the app.
final class IslandPanel: NSPanel {
    var onCancel: (() -> Void)?

    init(size: CGSize) {
        super.init(
            contentRect: CGRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        level = .statusBar
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isMovable = false
        ignoresMouseEvents = true
        // Returning the keyboard reorders the panel, which must not fade it.
        animationBehavior = .none
        // Leaving out .fullScreenAuxiliary keeps the island away from full-screen apps.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    }

    /// Command-W closes the island like any window.
    override func performClose(_ sender: Any?) { onCancel?() }

    override var canBecomeKey: Bool { true }

    // AppKit would otherwise push the panel below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    /// A panel that became key keeps the keyboard until another window takes it.
    /// Leaving the screen for a moment hands it back to the app the user was typing in.
    func returnKeyboard() {
        // The next visit starts without a focus ring.
        makeFirstResponder(nil)
        guard isKeyWindow else { return }
        orderOut(nil)
        orderFrontRegardless()
    }

    /// Arrow keys walk through the controls when the focused one has no use for them.
    override func keyDown(with event: NSEvent) {
        switch event.specialKey {
        case .downArrow, .rightArrow: sendTab(backward: false, like: event)
        case .upArrow, .leftArrow: sendTab(backward: true, like: event)
        default: super.keyDown(with: event)
        }
    }

    /// SwiftUI keeps its own focus order behind a single view, and Tab is the only way to walk it from AppKit.
    private func sendTab(backward: Bool, like event: NSEvent) {
        let characters = backward ? "\u{19}" : "\t"
        NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: backward ? .shift : [], timestamp: event.timestamp,
            windowNumber: windowNumber, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: 48
        ).map(sendEvent)
    }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }
}
