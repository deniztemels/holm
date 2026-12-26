import AVFoundation
import IslandCore

/// Writes down what somebody says for a new reminder or timer. Listens only from the click until they stop talking.
@Observable
final class DictationStore {
    enum State: Equatable { case off, preparing, listening, writing, blocked, failed }
    /// Nobody said anything for so long, or nothing more after the last word.
    private static let patience = 7.0
    private static let pause = 1.7

    private(set) var state = State.off
    /// How loud it is, from zero to one.
    private(set) var level = 0.0
    @ObservationIgnored var onText: ((String) -> Void)?
    /// The languages of this Mac. More than two would only guess more.
    @ObservationIgnored private let languages: [Locale]
    @ObservationIgnored private var ear: SpeechEar?
    @ObservationIgnored private var spoken = SpokenText()
    private let ending = Schedule()

    init(languages: [String] = Locale.preferredLanguages) { self.languages = languages.prefix(2).map(Locale.init) }

    var isOn: Bool { state == .preparing || state == .listening || state == .writing }

    /// macOS asks at the first time. Its question may close the island.
    func askAccess() async -> Bool {
        if AVCaptureDevice.authorizationStatus(for: .audio) == .authorized { return true }
        let isAllowed = await AVCaptureDevice.requestAccess(for: .audio)
        if !isAllowed { state = .blocked }
        return isAllowed
    }

    func start() {
        begin { ear, onLevel in try ear.listen(onLevel: onLevel) }
    }

    private func begin(_ open: @escaping (SpeechEar, @escaping @Sendable (Double) -> Void) throws -> Void) {
        guard !isOn else { return }
        let ear = SpeechEar()
        self.ear = ear
        spoken = SpokenText()
        level = 0
        state = .preparing
        Task {
            do {
                guard let words = try await ear.prepare(languages) else { return end(ear, .failed) }
                // Stopped before it began.
                guard self.ear === ear else { return await ear.finish(keepingWords: false) }
                try open(ear) { level in
                    Task { @MainActor [weak self] in
                        guard let self, self.ear === ear, state == .listening else { return }
                        // Up at once and down slowly, like a voice looks.
                        self.level = max(level, self.level * 0.8)
                    }
                }
                state = .listening
                ending.once(after: Self.patience) { [weak self] in self?.finish() }
                for await heard in words {
                    guard self.ear === ear else { return }
                    let before = spoken.best
                    spoken.hear(heard.guess, in: heard.language)
                    guard let best = spoken.best, best != before else { continue }
                    onText?(best)
                    if state == .listening { ending.once(after: Self.pause) { [weak self] in self?.finish() } }
                }
                guard self.ear === ear else { return }
                let isDoubtful = spoken.isDoubtful, before = spoken.best
                spoken.settle()
                // A wild guess would only have to be deleted.
                if isDoubtful { if before != nil { onText?("") } } else if let best = spoken.best, best != before { onText?(best) }
                end(ear, isDoubtful ? .failed : .off)
            } catch {
                await ear.finish(keepingWords: false)
                end(ear, .failed)
            }
        }
    }

    /// Enough was said. The last words are still written down.
    func finish() {
        guard state == .listening, let ear else { return }
        state = .writing
        level = 0
        ending.cancel()
        Task { await ear.finish(keepingWords: true) }
    }

    /// Somebody types or leaves.
    func cancel() {
        ending.cancel()
        level = 0
        state = .off
        guard let ear else { return }
        self.ear = nil
        Task { await ear.finish(keepingWords: false) }
    }

    private func end(_ ear: SpeechEar, _ state: State) {
        guard self.ear === ear else { return }
        self.ear = nil
        ending.cancel()
        level = 0
        self.state = state
    }

    #if DEBUG
    func show(_ state: State, level: Double = 0) {
        self.state = state
        self.level = level
    }

    /// Listens to a file as if somebody said it, as fast as they would.
    func hear(_ url: URL) {
        begin { [weak self] ear, _ in
            let file = try AVAudioFile(forReading: url)
            Task {
                while file.framePosition < file.length {
                    guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 2048) else { break }
                    try file.read(into: buffer)
                    ear.take(buffer)
                    try await Task.sleep(for: .seconds(Double(buffer.frameLength) / file.processingFormat.sampleRate))
                }
                // Nobody stops within the last letter.
                if let silence = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 16_000) {
                    silence.frameLength = 16_000
                    ear.take(silence)
                }
                self?.finish()
            }
        }
    }
    #endif
}
