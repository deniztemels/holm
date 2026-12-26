import Foundation
import Testing
@testable import IslandCore

struct SpokenTextTests {
    @Test func theSureLanguageWins() {
        var spoken = SpokenText()
        #expect(spoken.best == nil && spoken.isDoubtful)
        spoken.hear(.init(text: "Give me Baka", confidence: 0.22), in: "en")
        #expect(spoken.best == "Give me Baka")
        spoken.hear(.init(text: "25 dakika", confidence: 0.96), in: "tr")
        #expect(spoken.best == "25 dakika" && !spoken.isDoubtful)
        spoken.hear(.init(text: "", confidence: 1), in: "de")
        #expect(spoken.best == "25 dakika")
    }

    @Test func theLineDoesNotFlicker() {
        var spoken = SpokenText()
        spoken.hear(.init(text: "Call mom", confidence: 0.5), in: "en")
        spoken.hear(.init(text: "Kalma aman", confidence: 0.6), in: "tr")
        #expect(spoken.best == "Call mom")
        spoken.settle()
        #expect(spoken.best == "Kalma aman")
        spoken.hear(.init(text: "Call mom on Friday", confidence: 0.95), in: "en")
        #expect(spoken.best == "Call mom on Friday")
    }

    @Test func aGuessIsNotEnough() {
        var spoken = SpokenText()
        spoken.hear(.init(text: "Neo", confidence: 0.07), in: "en")
        #expect(spoken.isDoubtful)
    }

    @Test(arguments: [
        ("Cuma günü saat 3:00'te toplantı.", "Cuma günü saat 3'te toplantı"), ("Yarın saat 14:00'te dişçi", "Yarın saat 14:00'te dişçi"),
        ("Tomorrow at 2:00 PM dentist", "Tomorrow at 2:00 PM dentist"), ("Call mom on Friday at three", "Call mom on Friday at 3"),
        ("Look at them", "Look at them"), (" Ekmek al! ", "Ekmek al"), ("Saat 3:30'da çay", "Saat 3:30'da çay")
    ])
    func isWrittenAsSomebodyWouldTypeIt(heard: String, written: String) {
        #expect(SpokenText.written(heard) == written)
    }
}
