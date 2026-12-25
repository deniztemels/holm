import Foundation

extension String {
    /// Letters, digits and signs, but no keys that only do something. Function keys come as private characters.
    var isTyped: Bool {
        !isEmpty && unicodeScalars.allSatisfy { !CharacterSet.controlCharacters.contains($0) && $0.properties.generalCategory != .privateUse }
    }
}
