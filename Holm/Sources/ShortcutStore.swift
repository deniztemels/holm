import Carbon
import IslandCore

/// The shortcut that opens the island from any app. Hot keys need no Accessibility permission.
@Observable
final class ShortcutStore {
    enum Problem { case usedByMacOS, usedByAnotherApp, refused }

    private static let key = "shortcut"
    private static let identifier = EventHotKeyID(signature: 0x4C41_544C, id: 1)

    /// Nothing when the user removed the shortcut.
    private(set) var shortcut: KeyShortcut?
    private(set) var problem: Problem?
    @ObservationIgnored var onPress: (() -> Void)?
    @ObservationIgnored private var hotKey: EventHotKeyRef?
    @ObservationIgnored private var handler: EventHandlerRef?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let isLive: Bool

    init(defaults: UserDefaults = .standard, isLive: Bool = true) {
        self.defaults = defaults
        self.isLive = isLive
        // An empty value means that the user removed the shortcut. Only a missing one stands for the default.
        shortcut = if let data = defaults.data(forKey: Self.key) {
            try? JSONDecoder().decode(KeyShortcut.self, from: data)
        } else {
            .standard
        }
    }

    /// Ready to press. False when there is none or macOS refused it.
    var isActive: Bool { shortcut != nil && problem == nil }

    func start() {
        guard isLive else { return }
        installHandler()
        register()
    }

    func set(_ shortcut: KeyShortcut?) {
        self.shortcut = shortcut
        defaults.set(try? JSONEncoder().encode(shortcut), forKey: Self.key)
        register()
    }

    /// While a new shortcut is being typed, the old one must not open the island.
    func pause() { unregister() }
    func resume() { register() }

    #if DEBUG
    func show(_ problem: Problem?) { self.problem = problem }
    #endif

    private func register() {
        guard isLive else { return }
        unregister()
        problem = nil
        guard let shortcut else { return }
        guard !Self.isUsedByMacOS(shortcut) else {
            problem = .usedByMacOS
            return
        }
        // macOS only reports another app when both ask for exclusive use. An exclusive hot key would silence
        // every other app with the same shortcut, so that is only a short test before the shared registration.
        var test: EventHotKeyRef?
        let testStatus = Self.register(shortcut, OptionBits(kEventHotKeyExclusive), &test)
        if let test { UnregisterEventHotKey(test) }
        guard testStatus != OSStatus(eventHotKeyExistsErr) else {
            problem = .usedByAnotherApp
            return
        }
        if Self.register(shortcut, OptionBits(kEventHotKeyNoOptions), &hotKey) != noErr { problem = .refused }
    }

    private func unregister() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = nil
    }

    private static func register(_ shortcut: KeyShortcut, _ options: OptionBits, _ hotKey: inout EventHotKeyRef?) -> OSStatus {
        RegisterEventHotKey(
            shortcut.keyCode, shortcut.modifiers.rawValue, identifier, GetEventDispatcherTarget(), options, &hotKey
        )
    }

    private func installHandler() {
        guard handler == nil else { return }
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        // Lives as long as the app, like this store.
        InstallEventHandler(GetEventDispatcherTarget(), { _, _, context in
            guard let context else { return OSStatus(eventNotHandledErr) }
            let store = Unmanaged<ShortcutStore>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { store.onPress?() }
            return noErr
        }, 1, &event, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    private static func isUsedByMacOS(_ shortcut: KeyShortcut) -> Bool {
        var list: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&list) == noErr,
              let keys = list?.takeRetainedValue() as? [[String: Any]] else { return false }
        return keys.contains {
            $0[kHISymbolicHotKeyEnabled] as? Bool == true
                && $0[kHISymbolicHotKeyCode] as? Int == Int(shortcut.keyCode)
                && $0[kHISymbolicHotKeyModifiers] as? Int == Int(shortcut.modifiers.rawValue)
        }
    }
}
