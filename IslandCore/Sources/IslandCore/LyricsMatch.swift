import Foundation

/// Finds the lyrics of a track among the answers of a database that everybody writes to.
/// Lyrics of another recording would run beside the song, so a doubtful answer is none.
public enum LyricsMatch {
    /// What the database says about one recording.
    public struct Record: Decodable, Sendable {
        public var trackName: String?
        public var artistName: String?
        public var duration: Double?
        public var syncedLyrics: String?

        public init(trackName: String?, artistName: String?, duration: Double?, syncedLyrics: String?) {
            self.trackName = trackName
            self.artistName = artistName
            self.duration = duration
            self.syncedLyrics = syncedLyrics
        }
    }

    /// Another cut of the same song is off by more than this.
    private static let tolerance = 3.0
    /// Says something about the recording and not about the song.
    private static let remarks = ["feat", "ft.", "with ", "remaster", "version", "edit", "mono", "stereo", "deluxe", "bonus", "from "]

    public static func best(among records: [Record], title: String, artist: String, duration: Double) -> Lyrics? {
        let wantedTitle = key(cleaned(title))
        let wantedArtist = key(artist)
        guard !wantedTitle.isEmpty, !wantedArtist.isEmpty else { return nil }
        let fitting = records.compactMap { record -> (distance: Double, text: String)? in
            guard let text = record.syncedLyrics, !text.isEmpty, let length = record.duration, abs(length - duration) <= tolerance else { return nil }
            guard let name = record.trackName, key(cleaned(name)) == wantedTitle else { return nil }
            guard let other = record.artistName.map(key), isSame(other, wantedArtist) else { return nil }
            return (abs(length - duration), text)
        }
        return fitting.sorted { $0.distance < $1.distance }.lazy.compactMap { Lyrics(lrc: $0.text) }.first
    }

    /// The name of the song alone, which finds more than the name of the recording.
    public static func cleaned(_ title: String) -> String {
        var name = title.replacing(#/^\d{1,2}\.\s+/#, with: "")
        name = name.replacing(#/\s*[(\[]([^)\]]*)[)\]]/#) { isRemark($0.output.1) ? "" : String($0.output.0) }
        if let dash = name.range(of: " - ", options: .backwards), isRemark(name[dash.upperBound...]) { name = String(name[..<dash.lowerBound]) }
        let result = name.trimmingCharacters(in: .whitespaces)
        return result.isEmpty ? title : result
    }

    private static func isRemark(_ text: Substring) -> Bool {
        let text = text.lowercased()
        return remarks.contains { text.contains($0) }
    }

    /// One of them may name a guest as well.
    private static func isSame(_ one: String, _ other: String) -> Bool {
        one == other || (min(one.count, other.count) >= 3 && (one.contains(other) || other.contains(one)))
    }

    /// Letters and digits only, without accents. A dotless i has none to lose, so it is replaced.
    private static func key(_ text: String) -> String {
        text.replacing("ı", with: "i").folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US"))
            .filter { $0.isLetter || $0.isNumber }
    }
}
