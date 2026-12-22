import AppKit

/// Owns the panel, keeps it centered, and lets clicks outside the island reach the apps below.
final class IslandController {
    private let model: IslandModel
    private let panel = IslandPanel(size: IslandLayout.panelSize)
    private var monitors: [Any] = []
    var closesOnOutsideClick = true

    #if DEBUG
    /// Replaces the real pointer, so pictures do not depend on where the mouse rests.
    var simulatedPointer: CGPoint? {
        didSet { updateHitTesting() }
    }
    var isKey: Bool { panel.isKeyWindow }
    var appearance: NSAppearance? {
        get { panel.appearance }
        set { panel.appearance = newValue }
    }
    #endif

    private var pointer: CGPoint {
        #if DEBUG
        simulatedPointer ?? NSEvent.mouseLocation
        #else
        NSEvent.mouseLocation
        #endif
    }

    init(model: IslandModel) {
        self.model = model
        let hostingView = IslandHostingView(rootView: IslandView(model: model))
        hostingView.sizingOptions = []
        hostingView.onMouseMove = { [weak self] in self?.updateHitTesting() }
        panel.contentView = hostingView
        panel.onCancel = { [weak model] in model?.collapse() }
        model.onModeChange = { [weak self] in self?.modeDidChange() }
        installMonitors()
    }

    func show() {
        reposition()
        panel.orderFrontRegardless()
    }

    private func installMonitors() {
        let moved = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            self?.updateHitTesting()
        }
        let clicked = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self, closesOnOutsideClick, model.mode.isOpen else { return }
            model.collapse()
        }
        monitors = [moved, clicked].compactMap(\.self)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(reposition),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    @objc private func reposition() {
        // The first screen is always the one that carries the menu bar.
        guard let screen = NSScreen.screens.first else { return }
        let size = IslandLayout.panelSize
        let origin = CGPoint(x: screen.frame.midX - size.width / 2, y: screen.frame.maxY - size.height)
        panel.setFrame(CGRect(origin: origin, size: size), display: true)
    }

    private func modeDidChange() {
        updateHitTesting()
        if model.mode.isOpen, !DebugOptions.staysInactive {
            panel.makeKey()
        }
    }

    private func updateHitTesting() {
        let layout = IslandLayout(mode: model.mode, isHovering: model.isHovering)
        let frame = CGRect(
            x: panel.frame.midX - layout.width / 2,
            y: panel.frame.maxY - layout.height,
            width: layout.width,
            // The pointer can rest on the very top row of the screen.
            height: layout.height + 1
        )
        let isInside = NSMouseInRect(pointer, frame, false)
        if panel.ignoresMouseEvents == isInside { panel.ignoresMouseEvents = !isInside }
        if model.isHovering != isInside { model.isHovering = isInside }
    }
}
