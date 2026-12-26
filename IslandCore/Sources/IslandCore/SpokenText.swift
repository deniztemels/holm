import Foundation

/// What was understood when several languages listen to the same words.
public struct SpokenText: Equatable, Sendable {
    /// Below this it is only a guess.
    static let doubt = 0.1

    public struct Guess: Equatable, Sendable {
        public var text: String
        /// From zero to one.
        public var confidence: Double

        public init(text: String, confidence: Double) {
            self.text = text
            self.confidence = confidence
        }
    }

    private var guesses: [String: Guess] = [:]

    public init() {}

    /// While somebody still speaks, a language has to be clearly better to take the line from the other one. Otherwise the words would flicker.
    static let lead = 0.2
    private var leader: String?

    public mutating func hear(_ guess: Guess, in language: String) {
        guesses[language] = guess
        guard let surest, let leader, let current = guesses[leader], !current.text.isEmpty else { return leader = surest }
        if let other = guesses[surest], other.confidence > current.confidence + Self.lead { self.leader = surest }
    }

    /// Everything was said, so now the better one wins however close it is.
    public mutating func settle() { leader = surest }

    /// The language that is most sure of itself. A wrong one hears words as well, but doubts them.
    private var surest: String? {
        guesses.filter { !$0.value.text.isEmpty }.max { ($0.value.confidence, $0.value.text.count, $0.key) < ($1.value.confidence, $1.value.text.count, $1.key) }?.key
    }

    public var best: String? { leader.flatMap { guesses[$0] }.map { Self.written($0.text) } }

    /// Nobody understood enough to write it down.
    public var isDoubtful: Bool { guesses.values.allSatisfy { $0.text.isEmpty || $0.confidence < Self.doubt } }

    /// As somebody would type it. A machine writes "at three" out and turns "saat üçte" into "3:00'te", which would be in the middle of the night.
    static func written(_ text: String) -> String {
        var text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        while let last = text.last, ".,!?".contains(last) { text.removeLast() }
        text = text.replacing(/\b([1-9]|1[0-2]):00\b(?!\s*[AaPp]\.?[Mm])/) { "\($0.1)" }
        let numbers = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
        return text.replacing(/\b([Aa]t) ([a-z]+)\b/) { match in
            numbers.firstIndex(of: String(match.2)).map { "\(match.1) \($0 + 1)" } ?? String(match.0)
        }
    }
}
