import AppKit
import Quartz
import IslandCore

/// Floats above the menu bar and accepts input without activating the app.
final class IslandPanel: NSPanel {
    var onCancel: (() -> Void)?
    /// Text that no view wanted. Returns whether it was used.
    var onType: ((String) -> Bool)?
    var onCopy: (() -> Bool)?
    var onSwipe: ((SwipeTracker.Turn) -> Void)?
    /// An arrow to the side that nothing on the page wanted. Returns whether it was used.
    var onArrow: ((SwipeTracker.Turn, _ isRepeat: Bool) -> Bool)?
    var onClosedGesture: ((ClosedGesture.Event) -> Void)?
    /// Asked when two fingers touch down. The answer holds until they lift, whatever opens or closes meanwhile.
    var turnsPages: (() -> Bool)?
    /// Asked at the same moment: whether the pages move with the fingers or only turn at the end.
    var pagesFollow: (() -> Bool)?
    var onPageDrag: ((PageStep) -> Void)?
    var onClosedPull: ((Double) -> Void)?
    var onContextMenu: ((NSEvent) -> Void)?
    var onPress: ((Bool) -> Void)?
    var onHold: ((Bool) -> Void)?
    /// How far a press that began on the closed island has pulled it down. Nil at the end of every press.
    var onDropPull: ((Double?) -> Void)?
    /// Where the mouse went down, as long as it may pull a drop.
    private var dropStart: Double?
    enum PageStep {
        case begin
        case move(Double)
        case end(SwipeTracker.Turn?, velocity: Double)
    }

    /// Set while the fingers that touch the open island may move its pages.
    private var pageDrag: PageDrag?
    /// The rest of a movement that went to the pages must not scroll what lies on them.
    private var dropsMomentum = false
    private var swipe = SwipeTracker()
    private var closedGesture = ClosedGesture()
    private var isTurningPages = true
    /// The fingers move something on the page that lies on its side.
    private var movesContent = false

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
        collectionBehavior = Self.usualBehavior
    }

    /// Leaving out .fullScreenAuxiliary keeps the island away from full-screen apps.
    private static let usualBehavior: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

    /// The user sent the island away for a while.
    var isHiddenByUser = false {
        didSet {
            guard isHiddenByUser != oldValue else { return }
            if isHiddenByUser { orderOut(nil) } else { orderFrontRegardless() }
        }
    }

    var joinsFullScreen = false {
        didSet {
            guard joinsFullScreen != oldValue else { return }
            collectionBehavior = joinsFullScreen ? Self.usualBehavior.union(.fullScreenAuxiliary) : Self.usualBehavior
            guard !isHiddenByUser else { return }
            // A window only enters or leaves the space of a full-screen app when it is ordered again.
            if !joinsFullScreen { orderOut(nil) }
            orderFrontRegardless()
        }
    }

    /// Two fingers sideways turn the page of the open island wherever the pointer rests. The views still get the event for scrolling.
    override func sendEvent(_ event: NSEvent) {
        KeyboardUse.shared.note(event)
        if event.type == .rightMouseDown || (event.type == .leftMouseDown && event.modifierFlags.contains(.control)) {
            onContextMenu?(event)
            return
        }
        if event.type == .leftMouseDown { onPress?(true) }
        if event.type == .leftMouseUp {
            onPress?(false)
            onDropPull?(nil)
            dropStart = nil
            // The control hears of it first, because the island may close.
            super.sendEvent(event)
            onHold?(false)
            return
        }
        // Something from the shelf leaves for another app, and there the island would be in the way.
        if event.type == .leftMouseDown, !(contentView?.hitTest(event.locationInWindow) is ShelfDragView) {
            onHold?(true)
            dropStart = turnsPages?() == false ? event.locationInWindow.y : nil
        }
        if event.type == .leftMouseDragged, let dropStart { onDropPull?(dropStart - event.locationInWindow.y) }
        if event.type == .scrollWheel, event.momentumPhase.isEmpty {
            if event.phase == .began {
                movesContent = (contentView?.hitTest(event.locationInWindow) as? ScrollWheelView)?.sidewaysStep != nil
                isTurningPages = turnsPages?() ?? true
                pageDrag = pagesFollow?() == true ? PageDrag() : nil
                dropsMomentum = false
                swipe.begin()
                closedGesture.begin()
            }
            if movesContent {
                // All of it belongs to what lies below the pointer.
            } else if pageDrag != nil {
                guard dragPage(with: event) else { return }
            } else if !event.phase.isEmpty {
                follow(event)
            }
        } else if event.type == .scrollWheel, dropsMomentum {
            return
        }
        super.sendEvent(event)
    }

    /// Returns whether the views still get the event. They always hear the beginning and the end, or a scroll view would wait forever.
    private func dragPage(with event: NSEvent) -> Bool {
        let wasHorizontal = pageDrag?.axis == .horizontal
        switch event.phase {
        case .began, .changed:
            pageDrag?.move(x: event.scrollingDeltaX, y: event.scrollingDeltaY, at: event.timestamp)
            guard let drag = pageDrag, drag.axis != .vertical else { return true }
            guard drag.axis == .horizontal else { return event.phase == .began }
            if !wasHorizontal { onPageDrag?(.begin) }
            onPageDrag?(.move(drag.translation))
            return event.phase == .began
        case .ended, .cancelled:
            if let drag = pageDrag, wasHorizontal {
                dropsMomentum = true
                let isCancelled = event.phase == .cancelled
                onPageDrag?(.end(isCancelled ? nil : drag.turn(at: event.timestamp), velocity: isCancelled ? 0 : drag.velocity(at: event.timestamp)))
            }
            pageDrag = nil
            return true
        default:
            return true
        }
    }

    /// A mouse wheel has no phase and stays out of this, because it turns too easily by accident.
    private func follow(_ event: NSEvent) {
        if isTurningPages {
            if let turn = swipe.move(x: event.scrollingDeltaX, y: event.scrollingDeltaY) { onSwipe?(turn) }
            return
        }
        switch closedGesture.move(x: event.scrollingDeltaX, y: event.scrollingDeltaY) {
        // With natural scrolling the content follows the fingers; the volume should rise with them.
        case .level(let points): onClosedGesture?(.level(event.isDirectionInvertedFromDevice ? -points : points))
        case let event?: onClosedGesture?(event)
        case nil: break
        }
        onClosedPull?(event.phase == .ended || event.phase == .cancelled ? 0 : closedGesture.pull)
    }

    /// Command-C, for a page that has something to copy.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let isCopy = event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command && event.charactersIgnoringModifiers == "c"
        return isCopy && onCopy?() == true || super.performKeyEquivalent(with: event)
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
        guard isKeyWindow, !isHiddenByUser else { return }
        orderOut(nil)
        orderFrontRegardless()
    }

    /// Arrow keys that the focused control has no use for. Up and down walk through the controls, left and right turn the pages.
    override func keyDown(with event: NSEvent) {
        // Option writes letters as well, Command and Control never do.
        if event.modifierFlags.isDisjoint(with: [.command, .control]), let text = event.characters, onType?(text) == true { return }
        switch event.specialKey {
        case .rightArrow where onArrow?(.next, event.isARepeat) == true, .leftArrow where onArrow?(.previous, event.isARepeat) == true: break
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

    // The preview of macOS looks for somebody who knows the files.
    nonisolated override func acceptsPreviewPanelControl(_ panel: QLPreviewPanel!) -> Bool { true }

    // AppKit calls these on the main thread and only forgot to say so.
    nonisolated override func beginPreviewPanelControl(_ panel: QLPreviewPanel!) { MainActor.assumeIsolated { ShelfPreview.shared.takeControl() } }

    nonisolated override func endPreviewPanelControl(_ panel: QLPreviewPanel!) { MainActor.assumeIsolated { ShelfPreview.shared.giveControlBack() } }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }
}
