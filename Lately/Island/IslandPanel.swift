import AppKit
import IslandCore

/// Floats above the menu bar and accepts input without activating the app.
final class IslandPanel: NSPanel {
    var onCancel: (() -> Void)?
    var onSwipe: ((SwipeTracker.Turn) -> Void)?
    private var swipe = SwipeTracker()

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
        // The island is black like the bezel in every appearance.
        appearance = NSAppearance(named: .darkAqua)
        hidesOnDeactivate = false
        isMovable = false
        ignoresMouseEvents = true
        // Returning the keyboard reorders the panel, which must not fade it.
        animationBehavior = .none
        // Leaving out .fullScreenAuxiliary keeps the island away from full-screen apps.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    }

    /// Two fingers sideways turn the page wherever the pointer rests. The views still get the event for scrolling.
    override func sendEvent(_ event: NSEvent) {
        KeyboardUse.shared.note(event)
        if event.type == .scrollWheel, event.momentumPhase.isEmpty {
            if event.phase == .began { swipe.begin() }
            if !event.phase.isEmpty, let turn = swipe.move(x: event.scrollingDeltaX, y: event.scrollingDeltaY) { onSwipe?(turn) }
        }
        super.sendEvent(event)
    }

    /// Command-W closes the island like any window.
    override func performClose(_ sender: Any?) { onCancel?() }

    override var canBecomeKey: Bool { true }

    /// Glass turns into a milky pane that hides what lies behind it while its window is not key, and this panel seldom is.
    /// AppKit has no public switch for that, so this answers its internal question. Without the method the glass is only less clear.
    @objc(_hasActiveAppearance) func hasActiveAppearance() -> Bool { true }

    // AppKit would otherwise push the panel below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    /// A panel that became key keeps the keyboard until another window takes it.
    /// Leaving the screen for a moment hands it back to the app the user was typing in.
    func returnKeyboard() {
        // The next visit starts without a focus ring.
        makeFirstResponder(nil)
        KeyboardUse.shared.end()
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
