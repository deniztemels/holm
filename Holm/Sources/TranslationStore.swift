import AppKit
import IslandCore
import Translation

/// Translates one text at a time. Everything happens on this Mac, with the languages that macOS has loaded.
@Observable
final class TranslationStore {
    enum State: Equatable {
        case working
        case done(String)
        /// macOS knows both languages but has not loaded them yet.
        case missing
        case failed(String)
    }

    private(set) var plan: TranslationPlan?
    private(set) var original = ""
    private(set) var state = State.working
    private(set) var hasCopied = false
    @ObservationIgnored private var work: Task<Void, Never>?
    private let endOfCopy = Schedule()

    func translate(_ text: String) {
        work?.cancel()
        original = text.trimmingCharacters(in: .whitespacesAndNewlines)
        state = .working
        hasCopied = false
        guard let plan = TranslationPlan(text, preferred: Locale.preferredLanguages) else {
            self.plan = nil
            return state = .failed("There is nothing to translate")
        }
        self.plan = plan
        work = Task {
            let source = Locale.Language(identifier: plan.source), target = Locale.Language(identifier: plan.target)
            let state: State
            switch await LanguageAvailability().status(from: source, to: target) {
            case .unsupported: state = .failed("macOS does not translate \(Self.name(of: plan.source))")
            case .supported: state = .missing
            case .installed:
                let answer = await Self.answer(for: plan.text, from: source, to: target)
                state = answer.map(State.done) ?? .failed("It could not be translated")
            @unknown default: state = .failed("It could not be translated")
            }
            if !Task.isCancelled { self.state = state }
        }
    }

    /// The languages may have been loaded in the meantime.
    func tryAgain() { translate(original) }

    func noteCopy() {
        hasCopied = true
        endOfCopy.once(after: 1.4) { [weak self] in self?.hasCopied = false }
    }

    static func name(of language: String) -> String { Locale(identifier: "en_US").localizedString(forIdentifier: language) ?? language }

    private nonisolated static func answer(for text: String, from source: Locale.Language, to target: Locale.Language) async -> String? {
        try? await TranslationSession(installedSource: source, target: target).translate(text).targetText
    }

    #if DEBUG
    func show(_ original: String, _ state: State) {
        work?.cancel()
        self.original = original
        self.state = state
        plan = TranslationPlan(original, preferred: ["en", "tr"])
    }
    #endif
}
