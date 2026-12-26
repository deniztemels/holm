import AVFAudio
import IslandCore

/// Plays the sound of keys. All of them are made before the first one is needed, so a stroke only has to start one.
nonisolated final class KeyPlayer: @unchecked Sendable {
    /// The engine rests when nobody types for so long, in seconds.
    private static let patience = 20.0
    /// A sound that is later than this belongs to nothing anymore, in seconds.
    private static let tolerance = 0.12
    /// How far apart the edges of the keyboard sound. All the way would be tiring with headphones.
    private static let width = 0.55

    private struct Sound: Hashable {
        var shape: KeyStroke.Shape
        var isDown: Bool
        var variation: Int
    }

    private let queue = DispatchQueue(label: "com.deniztemel.Lately.keys", qos: .userInteractive)
    // Only the queue touches everything below.
    private let engine = AVAudioEngine()
    /// Enough for a fast typist whose sounds overlap.
    private let players = (0..<12).map { _ in AVAudioPlayerNode() }
    private let bellPlayer = AVAudioPlayerNode()
    private var sounds: [Sound: AVAudioPCMBuffer] = [:]
    private var bell: AVAudioPCMBuffer?
    private var settings = KeySoundSettings()
    private var isConnected = false
    private var next = 0
    private var variation = 0
    private var lastStroke = DispatchTime.now()
    private var isWaitingToRest = false
    private var format: AVAudioFormat? { AVAudioFormat(standardFormatWithSampleRate: KeyVoice.rate, channels: 1) }

    init() {
        // Headphones came or went. The next stroke starts the engine for them.
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { [weak self] _ in
            guard let self else { return }
            queue.async { self.engine.stop() }
        }
    }

    func use(_ settings: KeySoundSettings) {
        queue.async { [self] in
            if sounds.isEmpty || settings.voice != self.settings.voice { load(settings.voice) }
            self.settings = settings
            engine.mainMixerNode.outputVolume = Float(settings.volume * settings.volume)
        }
    }

    func stop() {
        queue.async { [self] in
            engine.stop()
            sounds = [:]
        }
    }

    /// The first start takes a fifth of a second, so it happens before anybody types.
    func warmUp() {
        queue.async { [self] in _ = wake() }
    }

    func play(_ stroke: KeyStroke) {
        let moment = DispatchTime.now()
        queue.async { [self] in
            guard !sounds.isEmpty, settings.volume > 0, wake(), DispatchTime.now() < moment + Self.tolerance else { return }
            variation = (variation + 1) % KeyVoice.variations
            if let sound = sounds[Sound(shape: stroke.shape, isDown: stroke.isDown, variation: variation)] {
                let player = players[next]
                next = (next + 1) % players.count
                player.pan = Float(stroke.place * Self.width)
                player.scheduleBuffer(sound, at: nil, options: .interrupts)
            }
            if stroke.isReturn, stroke.isDown, settings.ringsOnReturn, let bell { bellPlayer.scheduleBuffer(bell, at: nil, options: .interrupts) }
        }
    }

    private func load(_ voice: KeyVoice) {
        sounds = [:]
        for shape in KeyStroke.Shape.allCases {
            for isDown in [true, false] {
                for variation in 0..<KeyVoice.variations {
                    sounds[Sound(shape: shape, isDown: isDown, variation: variation)] = buffer(of: voice.samples(shape, isDown: isDown, variation: variation))
                }
            }
        }
        if bell == nil { bell = buffer(of: KeyVoice.bell) }
    }

    private func buffer(of samples: [Float]) -> AVAudioPCMBuffer? {
        guard let format, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        channel.update(from: samples, count: samples.count)
        buffer.frameLength = AVAudioFrameCount(samples.count)
        return buffer
    }

    private func wake() -> Bool {
        lastStroke = .now()
        if !isWaitingToRest { restLater() }
        guard !engine.isRunning else { return true }
        if !isConnected {
            for player in players + [bellPlayer] {
                engine.attach(player)
                engine.connect(player, to: engine.mainMixerNode, format: format)
            }
            isConnected = true
        }
        engine.prepare()
        guard (try? engine.start()) != nil else { return false }
        for player in players + [bellPlayer] where !player.isPlaying { player.play() }
        return true
    }

    /// One look every now and then, and not a new timer for every key.
    private func restLater() {
        isWaitingToRest = true
        queue.asyncAfter(deadline: lastStroke + Self.patience) { [weak self] in
            guard let self else { return }
            if DispatchTime.now() < lastStroke + Self.patience { return restLater() }
            isWaitingToRest = false
            engine.pause()
        }
    }

    #if DEBUG
    func rest() { queue.async { [self] in engine.pause() } }

    /// How long the first and the second stroke take until they are on their way, in milliseconds.
    func measure(_ stroke: KeyStroke) async -> Double {
        await withCheckedContinuation { continuation in
            queue.async { [self] in
                let start = DispatchTime.now()
                guard wake() else { return continuation.resume(returning: -1) }
                queue.async { continuation.resume(returning: Double(DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds) / 1_000_000) }
                play(stroke)
            }
        }
    }
    #endif
}
