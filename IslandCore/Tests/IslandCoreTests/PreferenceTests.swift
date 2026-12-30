import Foundation
import Testing
@testable import IslandCore

struct PreferenceTests {
    @Test func modifiersAreWrittenInTheOrderOfMacOS() {
        #expect(KeyShortcut.Modifiers([.command, .shift, .option, .control]).symbols == "⌃⌥⇧⌘")
        #expect(KeyShortcut.standard.modifiers.symbols + (KeyShortcut.standard.fixedKeyName ?? "") == "⌥Space")
    }

    @Test func aShortcutNeedsAModifierOrAFunctionKey() {
        #expect(KeyShortcut.standard.isUsable)
        #expect(!KeyShortcut(keyCode: 0, modifiers: []).isUsable)
        #expect(!KeyShortcut(keyCode: 0, modifiers: .shift).isUsable)
        #expect(KeyShortcut(keyCode: 80, modifiers: []).isUsable)
    }

    @Test func aRemovedShortcutIsNotTheSameAsNoChoice() throws {
        let none: KeyShortcut? = nil
        let data = try JSONEncoder().encode(none)
        #expect(try JSONDecoder().decode(KeyShortcut?.self, from: data) == nil)
        let saved = try JSONEncoder().encode(KeyShortcut.standard)
        #expect(try JSONDecoder().decode(KeyShortcut?.self, from: saved) == .standard)
    }

    @Test func everyKindBelongsToOneGroup() {
        #expect(ActivityGroup.kinds(in: Set(ActivityGroup.allCases)) == Set(Activity.Kind.allCases))
        #expect(ActivityGroup.kinds(in: [.timer]) == [.timerFinished, .timerRunning, .breakRunning, .stopwatch, .stay])
    }
}
