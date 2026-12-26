import AppKit
import IslandCore
import OSLog

/// Owns the panel, keeps it centered, and lets clicks outside the island reach the apps below.
final class IslandController {
    /// Extra room around the shape before leaving counts as leaving.
    private static let exitMargin = 8.0

    private let model: IslandModel
    private let panel = IslandPanel(size: IslandLayout.panelSize)
    private let menu: IslandMenu
    private let endOfFullScreen = Schedule()
    private var monitors: [Any] = []
    private var dragWatcher = DragWatcher()
    /// Says how far a drag came, never what was dragged.
    private let log = Logger(subsystem: "com.deniztemel.Lately", category: "drag")
    /// Where the bubble last was, or the right side of a camera housing. Resting there keeps the quick look open even where that does not reach as far.
    private var bubble = CGRect.null
    /// The island as the pointer last found it. A click on a tab can lead to a lower page, whose edge and tabs
    /// move up and away from the pointer. That must not count as leaving.
    private var reached = CGRect.null
    var closesOnOutsideClick = true

    #if DEBUG
    /// Replaces the real pointer, so pictures do not depend on where the mouse rests.
    var simulatedPointer: CGPoint? {
        didSet { updateHitTesting() }
    }
    var window: NSPanel { panel }
    #endif

    /// The mouse button went down on a control of the open island. Whoever slides one does not look where the pointer is.
    private var isHeld = false

    private var pointer: CGPoint {
        #if DEBUG
        simulatedPointer ?? NSEvent.mouseLocation
        #else
        NSEvent.mouseLocation
        #endif
    }

    init(model: IslandModel) {
        self.model = model
        menu = IslandMenu(model: model)
        let hostingView = IslandHostingView(rootView: IslandView(model: model))
        hostingView.sizingOptions = []
        hostingView.onMouseMove = { [weak self] in self?.updateHitTesting() }
        panel.contentView = makeContainer(for: hostingView)
        connectPanel()
        connectModel()
        installMonitors()
    }

    private func makeContainer(for content: NSView) -> NSView {
        let container = DropContainerView(content: content)
        container.onEnter = { [weak model] in model?.beginDrop() }
        container.onExit = { [weak model] in model?.cancelDrop() }
        container.onDrop = { [weak model, log] items in
            log.notice("Dropped \(items.count) items, \(items.count { $0.file != nil }) of them files")
            model?.drop(items)
        }
        return container
    }

    private func connectPanel() {
        panel.onCancel = { [weak model] in model?.cancel() }
        panel.onType = { [weak model] in model?.type($0) ?? false }
        ShelfPreview.shared.onClose = { [weak self] in
            guard let self else { return }
            updateHitTesting()
            if model.wantsKeyboard, !DebugOptions.staysInactive { panel.makeKey() }
        }
        panel.onSwipe = { [weak model] in model?.turnPage($0) }
        panel.onCopy = { [weak model] in model?.copyPage() ?? false }
        panel.onArrow = { [weak model] in model?.turnPage($0, isRepeat: $1) ?? false }
        panel.turnsPages = { [weak model] in model?.isOpen ?? true }
        panel.pagesFollow = { [weak model] in model?.showsPages == true && !IslandMotion.reduceMotion }
        panel.onPageDrag = { [weak model] step in
            switch step {
            case .begin: model?.beginSwipe()
            case .move(let translation): model?.moveSwipe(by: translation)
            case .end(let turn, let velocity): model?.endSwipe(turn, velocity: velocity)
            }
        }
        panel.onClosedPull = { [weak model] in model?.pullClosed(by: $0) }
        panel.onClosedGesture = { [weak model] in model?.perform($0) }
        // Here and not in a button, because the island opens for a quick look before most clicks arrive.
        panel.onPress = { [weak model] isPressed in
            guard let model, !isPressed || !model.isOpen else { return }
            model.motion.setPressed(isPressed)
        }
        panel.onHold = { [weak self] isHeld in
            self?.isHeld = isHeld
            if !isHeld { self?.updateHitTesting() }
        }
        panel.onDropPull = { [weak model] in model?.pullDrop(by: $0) }
        panel.onContextMenu = { [weak self] event in
            guard let self, let view = panel.contentView else { return }
            menu.show(with: event, in: view)
        }
    }

    private func connectModel() {
        model.onPhaseChange = { [weak self] in self?.phaseDidChange() }
        model.onHiddenChange = { [weak self] in
            guard let self else { return }
            panel.isHiddenByUser = self.model.isHidden
            updateHitTesting()
        }
        model.onPlacementChange = { [weak self] in
            self?.reposition()
            self?.updateFullScreen()
        }
        model.isOnScreen = { [weak self] in self?.panel.occlusionState.contains(.visible) ?? false }
    }

    func show() {
        reposition()
        updateFullScreen()
        panel.orderFrontRegardless()
    }

    private func installMonitors() {
        let moved = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            self?.updateHitTesting()
        }
        let clicked = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self else { return }
            dragWatcher.mousePressed(changeCount: Self.dragPasteboard.changeCount)
            // The open shelf waits for the end of the press, because it may be the start of a drag to it.
            if closesOnClick, model.screen != .shelf { model.close() }
        }
        // A drag sends no mouseMoved, so the island would never notice files on their way.
        let dragged = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged) { [weak self] _ in
            self?.followDrag()
        }
        let released = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { [weak self] _ in
            guard let self else { return }
            let wasDragging = isDragging
            dragWatcher.mouseReleased(changeCount: Self.dragPasteboard.changeCount)
            if closesOnClick, model.screen == .shelf, !wasDragging, !NSMouseInRect(pointer, outline, false) { model.close() }
            // A drop on the island arrives by itself. Everything else ends here.
            if model.phase == .receiving, !dropArea.contains(pointer) { model.cancelDrop() }
        }
        monitors = [moved, clicked, dragged, released].compactMap(\.self)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(reposition),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    /// A preview belongs to the shelf, so the island waits below it.
    var closesOnClick: Bool { closesOnOutsideClick && model.isOpen && !model.isPinned && !ShelfPreview.shared.isVisible }

    @objc private func reposition() {
        guard let screen = IslandScreens.screen(for: model.preferences.screen) else { return }
        model.motion.screen = screen
        model.notch = DebugOptions.simulatedNotch ?? NotchGeometry(
            screenWidth: screen.frame.width,
            topInset: screen.safeAreaInsets.top,
            leftArea: screen.auxiliaryTopLeftArea.map { Double($0.width) },
            rightArea: screen.auxiliaryTopRightArea.map { Double($0.width) }
        )
        let size = IslandLayout.panelSize
        let origin = CGPoint(x: screen.frame.midX - size.width / 2, y: screen.frame.maxY - size.height)
        panel.setFrame(CGRect(origin: origin, size: size), display: true)
    }

    /// The island may cover a full-screen app always, or from an important announcement until it has closed again.
    private func updateFullScreen() {
        endOfFullScreen.cancel()
        let preference = model.preferences.fullScreen
        let calls = model.phase == .announcement && model.announced?.kind.isImportant == true
        if preference == .always || (preference == .important && (calls || (panel.joinsFullScreen && model.phase != .closed))) {
            panel.joinsFullScreen = true
        } else if panel.joinsFullScreen {
            // The closing movement still belongs on the screen.
            endOfFullScreen.once(after: 0.7) { [weak self] in self?.panel.joinsFullScreen = false }
        }
    }

    private func phaseDidChange() {
        updateHitTesting()
        updateFullScreen()
        if model.wantsKeyboard, !DebugOptions.staysInactive {
            panel.makeKey()
        } else if !model.isOpen {
            panel.returnKeyboard()
        }
    }

    // MARK: Things on their way

    private static let dragPasteboard = NSPasteboard(name: .drag)

    /// Around the closed island at the top edge.
    private var dropArea: CGRect {
        CGRect(x: panel.frame.midX - 200, y: panel.frame.maxY - 90, width: 400, height: 91)
    }

    /// Texts and links are often dragged close by, such as the tabs of a browser, so they have to come to the island itself.
    private var closeDropArea: CGRect {
        let height = (model.notch?.height ?? 24) + 6
        return CGRect(x: panel.frame.midX - 120, y: panel.frame.maxY - height, width: 240, height: height + 1)
    }

    /// Only the types are looked at, and only once something is on its way. The content is read after a drop.
    private var isDragging: Bool {
        let board = Self.dragPasteboard
        return dragWatcher.isDragging(changeCount: board.changeCount, hasContent: board.availableType(from: DropContainerView.types) != nil)
    }

    private func followDrag() {
        guard !model.isHidden, isDragging else { return }
        if model.isOpen {
            // No other event tells an open panel that something is above it.
            let ignoresMouse = !NSMouseInRect(pointer, outline, false)
            if panel.ignoresMouseEvents != ignoresMouse {
                panel.ignoresMouseEvents = ignoresMouse
                log.notice("A drag is \(ignoresMouse ? "beside" : "above", privacy: .public) the open island")
            }
            return
        }
        let isFile = Self.dragPasteboard.types?.contains(.fileURL) ?? false
        let area = isFile || model.phase == .receiving ? dropArea : closeDropArea
        if area.contains(pointer) {
            if model.phase != .receiving {
                log.notice("A drag came near the island")
                model.beginDrop()
            }
            panel.ignoresMouseEvents = false
        } else if model.phase == .receiving {
            model.cancelDrop()
        }
    }

    /// The island as it will rest, with its tabs and without its bubble.
    private var outline: CGRect { outline(of: model.layout) }

    private func outline(of layout: IslandLayout) -> CGRect {
        let width = layout.target.width
        let height = layout.gap + layout.target.height + (model.showsPages ? IslandLayout.tabReach : 0)
        // The pointer can rest on the very top row of the screen.
        return CGRect(x: panel.frame.midX - width / 2, y: panel.frame.maxY - height, width: width, height: height + 1)
    }

    private func updateHitTesting() {
        // While something is on its way the whole panel listens.
        guard model.phase != .receiving else { return }
        guard !model.isHidden else {
            model.movePointer(to: .outside)
            return
        }
        // Runs with every movement of the pointer, so everything is asked for once.
        let layout = model.layout
        let shape = outline(of: layout)
        let pointer = pointer
        let isClosed = model.phase == .closed
        if isClosed || !model.pointsAtSecond { bubble = .null }
        if layout.split > 0 {
            let center = panel.frame.midX + IslandLayout.Bubble.center(layout.bubble, beside: layout.width, split: layout.split)
            let reach = layout.bubble / 2 + 4
            bubble = CGRect(x: center - reach, y: shape.minY, width: reach * 2, height: shape.height)
        } else if isClosed, let notch = model.notch, model.second != nil {
            // The second activity has the side to the right of the camera.
            bubble = CGRect(x: panel.frame.midX + notch.width / 2, y: shape.minY, width: (shape.width - notch.width) / 2, height: shape.height)
        }
        let isOnBubble = NSMouseInRect(pointer, bubble, false)
        if isClosed { model.pointsAtSecond = isOnBubble }
        let isInside = NSMouseInRect(pointer, shape, false)
        if isInside { reached = shape } else if isClosed { reached = .null }
        let isInReach = NSMouseInRect(pointer, reached, false)
        // A level is smaller than the quick look it replaces, and the fingers that change it stay where they are.
        let position: HoverMachine.Pointer = if isInside || (isClosed && isOnBubble) || (model.shownLevel != nil && isInReach) {
            .over
        } else if NSMouseInRect(pointer, shape.insetBy(dx: -Self.exitMargin, dy: -Self.exitMargin), false)
            || (model.phase == .peek && isOnBubble) || (model.isOpen && isInReach)
            || ((model.isOpen || model.motion.drop.value > 0) && (isHeld || ShelfPreview.shared.isVisible)) {
            .near
        } else {
            .outside
        }
        // Only the shape itself takes clicks. The margin belongs to the apps below.
        let ignoresMouse = position != .over
        if panel.ignoresMouseEvents != ignoresMouse { panel.ignoresMouseEvents = ignoresMouse }
        model.movePointer(to: position)
    }
}
