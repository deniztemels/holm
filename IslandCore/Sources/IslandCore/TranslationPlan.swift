import NaturalLanguage

/// From which language into which one. Nobody has to choose: a text becomes the first language of the Mac, and a text in that one the second.
public struct TranslationPlan: Equatable, Sendable {
    public static let longestText = 5000
    /// Two letters are not enough to be sure, and then it is most likely one of the user's own languages.
    private static let doubt = 0.6

    public var text: String
    public var source: String
    public var target: String

    /// Nothing without words, or when there is no second language to go to.
    public init?(_ text: String, preferred: [String]) {
        let text = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.longestText))
        guard text.contains(where: \.isLetter) else { return nil }
        // "en-TR" is English for somebody in Turkey.
        var own: [String] = []
        for language in preferred.compactMap({ $0.split(separator: "-").first.map(String.init) }) where !own.contains(language) { own.append(language) }
        guard let source = Self.language(of: text, own: own) else { return nil }
        guard let target = own.first(where: { $0 != source }) ?? (source == "en" ? nil : "en") else { return nil }
        self.text = text
        self.source = source
        self.target = target
    }

    private static func language(of text: String, own: [String]) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        if let best = recognizer.languageHypotheses(withMaximum: 1).first, best.value >= doubt { return short(best.key) }
        recognizer.reset()
        recognizer.languageConstraints = own.map { NLLanguage($0) }
        recognizer.processString(text)
        return recognizer.dominantLanguage.map(short) ?? own.first
    }

    private static func short(_ language: NLLanguage) -> String {
        // Both ways to write Chinese keep their name, because they are translated differently.
        language.rawValue
    }
}
