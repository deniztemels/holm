import Foundation
import Testing
@testable import IslandCore

struct KeySoundTests {
    /// How often the sound crosses zero, weighted by nothing else. Enough to tell low from high.
    private func height(_ samples: [Float]) -> Double {
        let loud = samples.prefix(2400)
        return Double(zip(loud, loud.dropFirst()).count { $0 * $1 < 0 })
    }

    private func energy(_ samples: [Float]) -> Float { samples.reduce(0) { $0 + $1 * $1 } }

    @Test func aHeldKeyIsPressedOnce() {
        var board = KeyBoard()
        #expect(board.press(0)?.isDown == true)
        #expect(board.press(0) == nil)
        #expect(board.release(0)?.isDown == false)
        #expect(board.release(0) == nil)
    }

    @Test func shiftComesAndGoesAndCapsLockOnlyComes() {
        var board = KeyBoard()
        #expect([board.change(56), board.change(56)].map { $0?.isDown } == [true, false])
        #expect([board.change(57), board.change(57)].map { $0?.isDown } == [true, true])
        _ = board.press(3)
        board.forget()
        #expect(board.release(3) == nil)
    }

    @Test func keysSitWhereTheyAre() {
        #expect(KeyBoard.stroke(12, isDown: true).place < -0.7)
        #expect(KeyBoard.stroke(35, isDown: true).place > 0.4)
        #expect(KeyBoard.stroke(36, isDown: true).place == 1)
        #expect(KeyBoard.stroke(36, isDown: true).isReturn && KeyBoard.stroke(36, isDown: true).shape == .wide)
        #expect(KeyBoard.stroke(49, isDown: true).shape == .space && abs(KeyBoard.stroke(49, isDown: true).place) < 0.1)
        #expect(KeyBoard.stroke(999, isDown: true) == KeyStroke(shape: .letter, isDown: true))
    }

    @Test(arguments: KeyVoice.allCases) func soundsAreClean(_ voice: KeyVoice) {
        for shape in KeyStroke.Shape.allCases {
            for isDown in [true, false] {
                for variation in 0..<KeyVoice.variations {
                    let samples = voice.samples(shape, isDown: isDown, variation: variation)
                    #expect(samples.allSatisfy { $0.isFinite && abs($0) < 0.9 })
                    #expect(samples.first == 0 && samples.last == 0)
                    // Over before the next stroke of a fast typist.
                    #expect(energy(Array(samples.dropFirst(samples.count / 2))) < energy(samples) * 0.02)
                }
            }
        }
    }

    @Test(arguments: KeyVoice.allCases) func aKeySoundsLikeOne(_ voice: KeyVoice) {
        let down = voice.samples(.letter, isDown: true, variation: 0)
        #expect(energy(voice.samples(.letter, isDown: false, variation: 0)) < energy(down) / 3)
        #expect(height(voice.samples(.space, isDown: true, variation: 0)) < height(down))
        #expect(voice.samples(.letter, isDown: true, variation: 1) != down)
        #expect(voice.samples(.letter, isDown: true, variation: 0) == down)
    }

    @Test func voicesDiffer() {
        func height(_ voice: KeyVoice) -> Double { self.height(voice.samples(.letter, isDown: true, variation: 0)) }
        #expect(height(.felt) < height(.pebble))
        #expect(height(.walnut) < height(.brass))
        #expect(KeyVoice.bell.allSatisfy { abs($0) <= 0.31 })
    }

    @Test func settingsSurviveOtherVersions() throws {
        var settings = KeySoundSettings()
        settings.voice = .brass
        settings.volume = 0.3
        #expect(try JSONDecoder().decode(KeySoundSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let strange = Data(#"{"isOn": true, "voice": "marble", "volume": 7}"#.utf8)
        let read = try JSONDecoder().decode(KeySoundSettings.self, from: strange)
        #expect(read.isOn && read.voice == .walnut && read.volume == 1 && read.restsInCalls)
        #expect(!KeySoundSettings().isOn)
    }
}
