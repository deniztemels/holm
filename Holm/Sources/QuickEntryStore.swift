import Foundation
import IslandCore

/// The line that is being typed into the open island.
@Observable
final class QuickEntryStore {
    enum State { case typing, saving, done, failed }

    private(set) var text = ""
    private(set) var state = State.typing

    var entry: QuickEntry? { QuickEntry(text, now: .now, calendar: .current) }

    /// Returns whether the key was used. Function keys come as private characters.
    func type(_ typed: String) -> Bool {
        guard state == .typing || state == .failed else { return true }
        if typed == "\u{7F}" {
            state = .typing
            if !text.isEmpty { text.removeLast() }
            return true
        }
        guard !typed.isEmpty, typed.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) && $0.properties.generalCategory != .privateUse }) else { return false }
        state = .typing
        guard text.count + typed.count <= 120, !text.isEmpty || !typed.allSatisfy(\.isWhitespace) else { return true }
        text += typed
        return true
    }

    func change(to state: State) { self.state = state }

    /// Brings a line back after the island was closed.
    func restore(_ text: String, _ state: State) {
        self.text = text
        self.state = state
    }

    func clear() {
        text = ""
        state = .typing
    }
}
