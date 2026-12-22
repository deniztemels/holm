import AppKit
import IslandCore

/// Owns the panel, keeps it centered, and lets clicks outside the island reach the apps below.
final class IslandController {
    /// Extra room around the shape before leaving counts as leaving.
    private static let exitMargin = 8.0

    private let model: IslandModel
    private let panel = IslandPanel(size: IslandLayout.panelSize)
    private var monitors: [Any] = []
    var closesOnOutsideClick = true

    #if DEBUG
    /// Replaces the real pointer, so pictures do not depend on where the mouse rests.
    var simulatedPointer: CGPoint? {
        didSet { updateHitTesting() }
    }
    var window: NSPanel { panel }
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
        panel.onCancel = { [weak model] in model?.close() }
        model.onPhaseChange = { [weak self] in self?.phaseDidChange() }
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
            guard let self, closesOnOutsideClick, model.isOpen else { return }
            model.close()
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

    private func phaseDidChange() {
        updateHitTesting()
        if model.isOpen, !DebugOptions.staysInactive {
            panel.makeKey()
        } else if !model.isOpen {
            panel.returnKeyboard()
        }
    }

    private func updateHitTesting() {
        let layout = model.layout
        let width = max(layout.width, IslandLayout.minimumTarget.width)
        let height = max(layout.height, IslandLayout.minimumTarget.height)
        let shape = CGRect(
            x: panel.frame.midX - width / 2,
            y: panel.frame.maxY - height,
            width: width,
            // The pointer can rest on the very top row of the screen.
            height: height + 1
        )
        let position: HoverMachine.Pointer = if NSMouseInRect(pointer, shape, false) {
            .over
        } else if NSMouseInRect(pointer, shape.insetBy(dx: -Self.exitMargin, dy: -Self.exitMargin), false) {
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
