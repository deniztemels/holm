import Foundation

extension String {
    /// The same for every spelling of a word: without case, accents and wide letters.
    /// A dotless i has no accent to lose, so it is replaced.
    var searchKey: String {
        replacing("ı", with: "i").folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US"))
    }
}
