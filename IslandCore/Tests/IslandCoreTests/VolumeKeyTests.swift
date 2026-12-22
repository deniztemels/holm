import Testing
@testable import IslandCore

struct VolumeKeyTests {
    @Test func readsOnlyTheVolumeKeys() {
        #expect(VolumeKey.press(subtype: 8, data: 0x0A00) == .init(key: .up, isDown: true))
        #expect(VolumeKey.press(subtype: 8, data: 1 << 16 | 0x0A01) == .init(key: .down, isDown: true))
        #expect(VolumeKey.press(subtype: 8, data: 7 << 16 | 0x0B00) == .init(key: .mute, isDown: false))
        // Brightness, play, and an event about something else.
        #expect(VolumeKey.press(subtype: 8, data: 2 << 16 | 0x0A00) == nil)
        #expect(VolumeKey.press(subtype: 8, data: 16 << 16 | 0x0A00) == nil)
        #expect(VolumeKey.press(subtype: 7, data: 0x0A00) == nil)
    }

    @Test func stepsLandOnTheGridOfMacOS() {
        #expect(VolumeKey.step(from: 0.5, up: true, isFine: false) == 0.5625)
        #expect(VolumeKey.step(from: 0.5001, up: true, isFine: false) == 0.5625)
        #expect(VolumeKey.step(from: 0.4999, up: true, isFine: false) == 0.5625)
        #expect(VolumeKey.step(from: 0.53, up: false, isFine: false) == 0.5)
        #expect(VolumeKey.step(from: 0.5, up: false, isFine: true) == 0.484375)
    }

    @Test func stepsStayBetweenSilentAndFull() {
        #expect(VolumeKey.step(from: 1, up: true, isFine: false) == 1)
        #expect(VolumeKey.step(from: 0.01, up: false, isFine: false) == 0)
        #expect(VolumeKey.step(from: 0, up: false, isFine: true) == 0)
    }
}
