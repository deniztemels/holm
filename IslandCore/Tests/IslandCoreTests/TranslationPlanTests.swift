import Testing
@testable import IslandCore

struct TranslationPlanTests {
    private func way(_ text: String, _ preferred: [String] = ["en-TR", "tr-TR"]) -> String {
        TranslationPlan(text, preferred: preferred).map { "\($0.source) \($0.target)" } ?? "nothing"
    }

    @Test func findsTheWayByItself() {
        #expect(way("Meet at the ferry at seven") == "en tr")
        #expect(way("Yarın saat yedide iskelede buluşalım") == "tr en")
        #expect(way("Wir sehen uns morgen um sieben") == "de en")
        #expect(way("Meet at the ferry at seven", ["tr-TR", "en-GB"]) == "en tr")
    }

    @Test func aShortWordIsOneOfTheOwnLanguages() {
        #expect(["en tr", "tr en"].contains(way("ok")))
    }

    @Test func needsWordsAndASecondLanguage() {
        #expect(way("  123 ") == "nothing")
        #expect(way("Meet at the ferry at seven", ["en-US"]) == "nothing")
        #expect(way("Yarın saat yedide iskelede buluşalım", ["tr-TR"]) == "tr en")
        #expect(TranslationPlan(String(repeating: "word ", count: 5000), preferred: ["en", "tr"])?.text.count == TranslationPlan.longestText)
    }
}
