import AppKit
import IslandCore

/// A sound for every key, for people who miss a real keyboard. Off until somebody turns it on.
@Observable
final class KeySoundStore {
    private static let key = "keySounds"

    var settings: KeySoundSettings {
        didSet {
            guard settings != oldValue else { return }
            defaults.set(try? JSONEncoder().encode(settings), forKey: Self.key)
            update(from: oldValue)
        }
    }
    private(set) var isAllowed = true
    /// Somebody is in a call, and the others would hear every key.
    @ObservationIgnored var isInCall = false {
        didSet { if isInCall != oldValue { listen() } }
    }
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let player: KeyPlayer
    @ObservationIgnored private let listener: KeyListener
    @ObservationIgnored private var isListening = false
    @ObservationIgnored private var isStarted = false
    private let trial = Schedule()

    /// Somebody who never wanted it does not need it in the menu.
    var wasEverOn: Bool { settings.isOn || defaults.data(forKey: Self.key) != nil }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        settings = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(KeySoundSettings.self, from: $0) } ?? KeySoundSettings()
        let player = KeyPlayer()
        self.player = player
        listener = KeyListener { player.play($0) }
    }

    func start() {
        isStarted = true
        guard settings.isOn else { return }
        updateAccess()
        player.use(settings)
        listen()
    }

    /// Turned on in the settings, so now is the time to ask.
    func turn(_ isOn: Bool) {
        settings.isOn = isOn
        if isOn, !isAllowed { askForPermission() }
    }

    func updateAccess() {
        guard settings.isOn else { return }
        let access = CGPreflightListenEventAccess() || AXIsProcessTrusted()
        guard access != isAllowed else { return }
        isAllowed = access
        listen()
    }

    /// Opens the dialog of macOS, or its settings if it was answered before.
    func askForPermission() {
        if !CGRequestListenEventAccess() { SystemSettings.open(.inputMonitoring) }
        updateAccess()
    }

    /// A few keys of the chosen sound.
    func demonstrate() {
        player.use(settings)
        Task {
            for (shape, place) in [(KeyStroke.Shape.letter, -0.6), (.letter, 0.3), (.letter, -0.2), (.space, 0), (.letter, 0.6)] {
                player.play(KeyStroke(shape: shape, place: place, isDown: true))
                try? await Task.sleep(for: .seconds(0.07))
                player.play(KeyStroke(shape: shape, place: place, isDown: false))
                try? await Task.sleep(for: .seconds(0.06))
            }
        }
    }

    private func update(from old: KeySoundSettings) {
        guard isStarted else { return }
        if settings.isOn {
            if !old.isOn { updateAccess() }
            player.use(settings)
        }
        if settings.isOn != old.isOn || settings.clicksWithMouse != old.clicksWithMouse || settings.restsInCalls != old.restsInCalls {
            isListening = false
            listen()
        }
        // Heard once the slider rests.
        if settings.isOn, old.isOn, settings.voice != old.voice || settings.volume != old.volume { trial.once(after: 0.25) { [weak self] in self?.demonstrate() } }
    }

    private func listen() {
        guard isStarted else { return }
        guard settings.isOn, isAllowed, !(isInCall && settings.restsInCalls) else {
            isListening = false
            listener.stop()
            if !settings.isOn { player.stop() }
            return
        }
        if !isListening { startListening() }
    }

    private func startListening() {
        isListening = listener.start(withMouse: settings.clicksWithMouse)
        // Refused although it looked allowed. The settings then offer the button again.
        if isListening { player.warmUp() } else { isAllowed = false }
    }

    #if DEBUG
    /// The way of a real key without macOS in between, and how long the engine needs. Nobody hears it.
    func measure() async -> String {
        var silent = KeySoundSettings()
        silent.volume = 0.0001
        player.use(silent)
        let first = await player.measure(KeyStroke(shape: .letter, isDown: true)), second = await player.measure(KeyStroke(shape: .letter, isDown: false))
        player.rest()
        let again = await player.measure(KeyStroke(shape: .letter, isDown: true))
        var usage = rusage()
        func time() -> Double {
            getrusage(RUSAGE_SELF, &usage)
            return Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1_000_000
        }
        let start = time()
        // Ten keys a second, faster than anybody types.
        for index in 0..<50 {
            for isDown in [true, false] {
                if let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(index % 40), keyDown: isDown) { listener.receive(isDown ? .keyDown : .keyUp, event) }
                try? await Task.sleep(for: .seconds(0.05))
            }
        }
        let typing = (time() - start) / 5 * 100
        let idle = time()
        try? await Task.sleep(for: .seconds(4))
        let resting = (time() - idle) / 4 * 100
        player.stop()
        return String(format: "first %.1f ms, next %.2f ms, after a rest %.1f ms, typing %.1f %%, awake %.1f %%", first, second, again, typing, resting)
    }

    func show(_ settings: KeySoundSettings, isAllowed: Bool) {
        isStarted = false
        self.settings = settings
        self.isAllowed = isAllowed
    }
    #endif
}
