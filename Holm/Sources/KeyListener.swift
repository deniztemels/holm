import AppKit
import IslandCore

/// Notices that a key moves, in every app. It cannot change or stop a key, and a code is forgotten when its key comes up.
/// macOS shows it nothing while a password is typed. Has a thread of its own, because a late sound is worse than none.
nonisolated final class KeyListener: @unchecked Sendable {
    private let onStroke: @Sendable (KeyStroke) -> Void
    /// Guards the two below, which the main thread starts and stops.
    private let lock = NSLock()
    private var port: CFMachPort?
    private var loop: CFRunLoop?
    // Only the listening thread touches these.
    private var board = KeyBoard()

    init(onStroke: @escaping @Sendable (KeyStroke) -> Void) { self.onStroke = onStroke }

    /// False without the permission.
    func start(withMouse: Bool) -> Bool {
        stop()
        var kinds: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        if withMouse { kinds += [.leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp] }
        let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
            eventsOfInterest: kinds.reduce(0) { $0 | 1 << CGEventMask($1.rawValue) },
            callback: { _, type, event, context in
                if let context { Unmanaged<KeyListener>.fromOpaque(context).takeUnretainedValue().receive(type, event) }
                return Unmanaged.passUnretained(event)
            },
            // Lives as long as the app, like the stores.
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        // Handed over once, and then only the new thread waits for it.
        guard let port else { return false }
        nonisolated(unsafe) let handed = port
        lock.withLock { self.port = port }
        let thread = Thread { [self] in
            board.forget()
            let source = CFMachPortCreateRunLoopSource(nil, handed, 0)
            CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
            // Stopped before it began.
            let isWanted = lock.withLock { () -> Bool in
                guard self.port === handed else { return false }
                loop = CFRunLoopGetCurrent()
                return true
            }
            if isWanted { CFRunLoopRun() }
        }
        thread.name = "Holm keys"
        thread.qualityOfService = .userInteractive
        thread.start()
        return true
    }

    func stop() {
        lock.withLock {
            if let port { CFMachPortInvalidate(port) }
            if let loop { CFRunLoopStop(loop) }
            port = nil
            loop = nil
        }
    }

    func receive(_ type: CGEventType, _ event: CGEvent) {
        let stroke: KeyStroke?
        switch type {
        case .keyDown, .keyUp, .flagsChanged:
            let code = Int(event.getIntegerValueField(.keyboardEventKeycode))
            stroke = type == .keyDown ? board.press(code) : type == .keyUp ? board.release(code) : board.change(code)
        case .leftMouseDown, .rightMouseDown: stroke = KeyStroke(shape: .mouse, isDown: true)
        case .leftMouseUp, .rightMouseUp: stroke = KeyStroke(shape: .mouse, isDown: false)
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            board.forget()
            lock.withLock { if let port { CGEvent.tapEnable(tap: port, enable: true) } }
            stroke = nil
        default: stroke = nil
        }
        if let stroke { onStroke(stroke) }
    }
}
