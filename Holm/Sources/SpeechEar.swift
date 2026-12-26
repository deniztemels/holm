import AVFAudio
import IslandCore
import Speech

/// Turns sound into words on this Mac, in several languages at once. The sound is never kept and never leaves it.
nonisolated final class SpeechEar: @unchecked Sendable {
    struct Heard: Sendable {
        var language: String
        var guess: SpokenText.Guess
    }

    private struct Listener {
        var language: String
        var transcriber: DictationTranscriber
        var analyzer: SpeechAnalyzer
        var input: AsyncStream<AnalyzerInput>.Continuation
    }

    private let engine = AVAudioEngine()
    private var listeners: [Listener] = []
    private var format: AVAudioFormat?
    /// Only the thread of the sound touches it while it runs.
    private var converter: AVAudioConverter?
    private var isTapped = false

    /// Loads what macOS needs for the languages. Returns the words as they come, or nothing if none of them is known.
    func prepare(_ languages: [Locale]) async throws -> AsyncStream<Heard>? {
        var transcribers: [(String, DictationTranscriber)] = []
        for language in languages {
            guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: language), !transcribers.contains(where: { $0.0 == locale.identifier }) else { continue }
            let transcriber = DictationTranscriber(
                locale: locale, contentHints: [.shortForm], transcriptionOptions: [.punctuation],
                reportingOptions: [.volatileResults, .frequentFinalization], attributeOptions: [.transcriptionConfidence]
            )
            _ = try? await AssetInventory.reserve(locale: locale)
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) { try await request.downloadAndInstall() }
            transcribers.append((locale.identifier, transcriber))
        }
        guard !transcribers.isEmpty, let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: transcribers.map(\.1)) else { return nil }
        self.format = format
        let (words, output) = AsyncStream.makeStream(of: Heard.self)
        var readers: [Task<Void, Never>] = []
        for (language, transcriber) in transcribers {
            let (sound, input) = AsyncStream.makeStream(of: AnalyzerInput.self)
            let analyzer = SpeechAnalyzer(modules: [transcriber])
            try await analyzer.start(inputSequence: sound)
            listeners.append(Listener(language: language, transcriber: transcriber, analyzer: analyzer, input: input))
            readers.append(Task {
                var settled = SpokenText.Guess(text: "", confidence: 0)
                do {
                    for try await result in transcriber.results {
                        let guess = Self.guess(of: result.text)
                        let whole = Self.joined(settled, guess)
                        if result.isFinal { settled = whole }
                        output.yield(Heard(language: language, guess: whole))
                    }
                } catch { /* Then the other language is alone. */ }
            })
        }
        Task { [readers] in
            for reader in readers { await reader.value }
            output.finish()
        }
        return words
    }

    /// Opens the microphone. Tells how loud it is, from zero to one.
    func listen(onLevel: @escaping @Sendable (Double) -> Void) throws {
        let microphone = engine.inputNode, natural = microphone.outputFormat(forBus: 0)
        guard natural.sampleRate > 0, natural.channelCount > 0 else { throw CocoaError(.featureUnsupported) }
        microphone.installTap(onBus: 0, bufferSize: 2048, format: natural) { [weak self] buffer, _ in
            self?.take(buffer)
            onLevel(Self.loudness(of: buffer))
        }
        isTapped = true
        engine.prepare()
        try engine.start()
    }

    func take(_ buffer: AVAudioPCMBuffer) {
        guard let format else { return }
        if converter?.inputFormat != buffer.format { converter = AVAudioConverter(from: buffer.format, to: format) }
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * format.sampleRate / buffer.format.sampleRate).rounded(.up)) + 16
        guard let converter, let converted = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return }
        nonisolated(unsafe) var next: AVAudioPCMBuffer? = buffer
        converter.convert(to: converted, error: nil) { _, status in
            defer { next = nil }
            status.pointee = next == nil ? .noDataNow : .haveData
            return next
        }
        guard converted.frameLength > 0 else { return }
        for listener in listeners { listener.input.yield(AnalyzerInput(buffer: converted)) }
    }

    /// Closes the microphone. The last words still arrive, unless nobody wants them.
    func finish(keepingWords: Bool) async {
        if isTapped {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            isTapped = false
        }
        for listener in listeners {
            listener.input.finish()
            if keepingWords { try? await listener.analyzer.finalizeAndFinishThroughEndOfInput() } else { await listener.analyzer.cancelAndFinishNow() }
        }
        listeners = []
    }

    private static func joined(_ first: SpokenText.Guess, _ second: SpokenText.Guess) -> SpokenText.Guess {
        guard !first.text.isEmpty else { return second }
        let (a, b) = (Double(first.text.count), Double(second.text.count))
        return SpokenText.Guess(text: first.text + second.text, confidence: (first.confidence * a + second.confidence * b) / (a + b))
    }

    /// Every word knows how sure it is, and long ones count more.
    private static func guess(of text: AttributedString) -> SpokenText.Guess {
        var sum = 0.0, count = 0.0
        for run in text.runs {
            guard let confidence = run.transcriptionConfidence else { continue }
            let length = Double(text[run.range].characters.count)
            sum += confidence * length
            count += length
        }
        return SpokenText.Guess(text: String(text.characters), confidence: count > 0 ? sum / count : 0)
    }

    private static func loudness(of buffer: AVAudioPCMBuffer) -> Double {
        guard let channel = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return 0 }
        let samples = UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))
        let power = samples.reduce(0) { $0 + Double($1 * $1) } / Double(samples.count)
        // From a quiet room to somebody close by.
        return min(max((10 * log10(max(power, 1e-9)) + 50) / 35, 0), 1)
    }
}
