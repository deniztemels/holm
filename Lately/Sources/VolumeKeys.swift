import AppKit
import IslandCore

/// Takes the volume keys before macOS does, because its own display only stays away when it never hears of them.
/// Needs the Accessibility permission. Listens to nothing but the special keys, never to typing.
@Observable
final class VolumeKeys {
    private(set) var isAllowed = AXIsProcessTrusted()
    /// Asked for every key. A key that is not taken goes on to macOS as usual.
    @ObservationIgnored var onPress: ((VolumeKey, _ isFine: Bool) -> Bool)?
    @ObservationIgnored private var tap: CFMachPort?
    @ObservationIgnored private var source: CFRunLoopSource?
    /// The end of a press belongs to whoever got its beginning.
    @ObservationIgnored private var taken: Set<VolumeKey> = []
    @ObservationIgnored private var watch: Task<Void, Never>?

    /// Never asks for anything. Without the permission the keys stay with macOS.
    var isOn = false {
        didSet {
            guard isOn != oldValue else { return }
            if isOn { watchPermission() } else { watch?.cancel() }
            update()
        }
    }

    /// Opens the dialog of macOS that leads to its settings.
    func askForPermission() {
        // The constant of the framework is not safe for concurrency in Swift 6, and this is its value.
        isAllowed = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        update()
    }

    func update() {
        let isTrusted = AXIsProcessTrusted()
        if isTrusted != isAllowed { isAllowed = isTrusted }
        if isOn, isTrusted { start() } else { stop() }
    }

    /// macOS says that the list changed, and is ready to answer a moment later.
    private func watchPermission() {
        watch?.cancel()
        watch = Task { [weak self] in
            let changes = DistributedNotificationCenter.default().notifications(named: .init("com.apple.accessibility.api"))
            for await _ in changes.map({ _ in () }) {
                try? await Task.sleep(for: .seconds(0.5))
                self?.update()
            }
        }
    }

    private func start() {
        guard tap == nil else { return }
        let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: 1 << CGEventMask(NSEvent.EventType.systemDefined.rawValue),
            callback: { _, type, event, context in
                guard let context else { return Unmanaged.passUnretained(event) }
                let keys = Unmanaged<VolumeKeys>.fromOpaque(context).takeUnretainedValue()
                nonisolated(unsafe) let event = event
                let isTaken = MainActor.assumeIsolated { keys.receive(type, event) }
                return isTaken ? nil : Unmanaged.passUnretained(event)
            },
            // Lives as long as the app, like the stores.
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        guard let port else { return }
        tap = port
        source = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    private func stop() {
        guard let tap else { return }
        CFMachPortInvalidate(tap)
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        self.tap = nil
        source = nil
        taken = []
    }

    private func receive(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        }
        guard type.rawValue == NSEvent.EventType.systemDefined.rawValue, let event = NSEvent(cgEvent: event),
              let press = VolumeKey.press(subtype: Int(event.subtype.rawValue), data: event.data1) else { return false }
        guard press.isDown else { return taken.remove(press.key) != nil }
        let modifiers = event.modifierFlags.intersection([.shift, .option, .command, .control])
        // Option alone opens the sound settings of macOS.
        guard modifiers.isEmpty || modifiers == .shift || modifiers == [.shift, .option] else { return false }
        guard onPress?(press.key, modifiers == [.shift, .option]) == true else {
            taken.remove(press.key)
            return false
        }
        taken.insert(press.key)
        return true
    }
}
