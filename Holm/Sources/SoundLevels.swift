import AppKit
import IslandCore

/// Lets the bars beside a song follow the real sound. Listens only while the user wants it and somebody can see the bars.
@Observable
final class SoundLevels {
    static let shared = SoundLevels()
    /// Long enough for the quiet end of one song and the beginning of the next.
    private static let patience = 2.0

    /// Listens, but nothing arrives. Mostly because macOS was told not to allow it, which it does not say.
    private(set) var hearsNothing = false
    @ObservationIgnored private var isOn = false
    @ObservationIgnored private var isAsleep = false
    @ObservationIgnored private var isListening = false
    @ObservationIgnored private var hasHeard = false
    @ObservationIgnored private var lastSound = Date.distantPast
    @ObservationIgnored private let views = NSHashTable<WaveformLayerView>.weakObjects()
    @ObservationIgnored private lazy var tap = SoundTap { [weak self] in self?.step($0, isSilent: $1) }
    private let ending = Schedule()
    private let checking = Schedule()

    private init() {
        for (name, isAsleep) in [(NSWorkspace.screensDidSleepNotification, true), (NSWorkspace.screensDidWakeNotification, false)] {
            NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.isAsleep = isAsleep
                    self?.update()
                }
            }
        }
    }

    func turn(_ isOn: Bool) {
        self.isOn = isOn
        if !isOn { hearsNothing = false }
        update()
    }

    func add(_ view: WaveformLayerView) {
        views.add(view)
        update()
    }

    func remove(_ view: WaveformLayerView) {
        views.remove(view)
        update()
    }

    private func update() {
        let isWanted = isOn && !isAsleep && !views.allObjects.isEmpty
        if isWanted {
            ending.cancel()
            guard !isListening else { return }
            isListening = true
            hasHeard = false
            lastSound = .now
            checking.once(after: Self.patience + 1) { [weak self] in
                guard let self, isListening, !hasHeard else { return }
                hearsNothing = true
            }
            #if DEBUG
            if DebugOptions.pretendsSound { return pretend() }
            #endif
            tap.start()
        } else if isListening {
            // The bars change their place whenever the island opens, and starting again takes a moment.
            ending.once(after: isOn ? 1.5 : 0) { [weak self] in self?.stop() }
        }
    }

    private func stop() {
        isListening = false
        checking.cancel()
        tap.stop()
        views.allObjects.forEach { $0.follow(nil) }
    }

    private func step(_ heights: [Double], isSilent: Bool) {
        guard isListening else { return }
        let now = Date.now
        if !isSilent {
            lastSound = now
            hasHeard = true
            if hearsNothing { hearsNothing = false }
        }
        let isLost = now.timeIntervalSince(lastSound) > Self.patience
        // Without any sound the bars dance on their own, as they always did.
        for view in views.allObjects { view.follow(isLost ? nil : heights) }
    }

    #if DEBUG
    /// A beat that nobody hears, on the same way as the real sound. For pictures and measurements.
    private func pretend() {
        Task {
            let rate = 48_000.0
            var bands = SoundBands(rate: rate), place = 0
            // Made once, so that a measurement counts the listening and not the making.
            let song = (0..<96_000).map { Self.beat(at: Double($0) / rate) }
            while isListening {
                let heights = song[place..<(place + 1600)].withUnsafeBufferPointer { bands.hear($0) }
                place = (place + 1600) % song.count
                if let heights { step(heights, isSilent: bands.isSilent) }
                try? await Task.sleep(for: .seconds(1.0 / 30))
            }
        }
    }

    private static func beat(at time: Double) -> Float {
        func tone(_ frequency: Double) -> Double { sin(2 * .pi * frequency * time) }
        let bass = 0.4 * tone(70) * exp(-time.truncatingRemainder(dividingBy: 0.5) * 9)
        let warmth = 0.1 * tone(220) * (0.5 + 0.5 * cos(time * 3))
        let voice = 0.12 * tone(700) * (0.5 + 0.5 * sin(time * 5))
        let hat = 0.1 * tone(6500) * exp(-time.truncatingRemainder(dividingBy: 0.25) * 30)
        return Float(bass + warmth + voice + hat)
    }
    #endif
}
