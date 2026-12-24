import Foundation

/// Lyrics that know when each line is sung.
public struct Lyrics: Equatable, Sendable {
    public struct Line: Equatable, Identifiable, Sendable {
        public var id: Int
        /// In seconds from the start of the track.
        public var start: Double
        /// Empty while only instruments play.
        public var text: String

        public var isInterlude: Bool { text.isEmpty }
    }

    /// A shorter pause is only a breath between two lines.
    private static let interlude = 5.0

    public let lines: [Line]

    /// Reads the LRC format: `[01:23.45] A line`. Returns nothing if no line has both a time and words.
    public init?(lrc: String) {
        var shift = 0.0
        var found: [(start: Double, text: String)] = []
        for row in lrc.split(whereSeparator: \.isNewline) {
            var rest = row.drop(while: \.isWhitespace)
            var times: [Double] = []
            // The same words can come several times, with all their times in front.
            while rest.first == "[", let end = rest.firstIndex(of: "]") {
                let tag = rest[rest.index(after: rest.startIndex)..<end]
                if let time = Self.seconds(tag) {
                    times.append(time)
                } else if tag.lowercased().hasPrefix("offset:") {
                    // In milliseconds. Positive means that the words come earlier.
                    shift = (Double(tag.dropFirst(7).trimmingCharacters(in: .whitespaces)) ?? 0) / 1000
                }
                rest = rest[rest.index(after: end)...]
            }
            let text = Self.words(rest)
            found += times.map { ($0, text) }
        }
        guard found.contains(where: { !$0.text.isEmpty }) else { return nil }
        // The order of the file decides between two lines of the same time.
        let sorted = found.enumerated().sorted { ($0.element.start, $0.offset) < ($1.element.start, $1.offset) }
            .map { (start: max($0.element.start - shift, 0), text: $0.element.text) }

        var lines: [(start: Double, text: String)] = []
        if let first = sorted.first(where: { !$0.text.isEmpty }), first.start >= Self.interlude { lines.append((0, "")) }
        for (index, line) in sorted.enumerated() {
            guard line.text.isEmpty else {
                lines.append(line)
                continue
            }
            // The end of the song needs no dots.
            guard let next = sorted[(index + 1)...].first(where: { !$0.text.isEmpty }) else { break }
            if next.start - line.start >= Self.interlude, lines.last?.text.isEmpty != true { lines.append(line) }
        }
        self.lines = lines.enumerated().map { Line(id: $0.offset, start: $0.element.start, text: $0.element.text) }
    }

    /// The line that is sung at this moment. Nothing before the first one.
    public func index(at position: Double) -> Int? {
        lines.lastIndex { $0.start <= position }
    }

    public func end(of index: Int) -> Double? {
        lines.indices.contains(index + 1) ? lines[index + 1].start : nil
    }

    /// `01:23.45`, `1:23`, and now and then `01:23:45`.
    private static func seconds(_ tag: Substring) -> Double? {
        let parts = tag.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2 || parts.count == 3, let minutes = Int(parts[0]), minutes >= 0 else { return nil }
        guard let seconds = Double(parts.count == 3 ? "\(parts[1]).\(parts[2])" : String(parts[1])), (0..<60).contains(seconds) else { return nil }
        return Double(minutes) * 60 + seconds
    }

    /// Some files also give the time of every word.
    private static func words(_ text: Substring) -> String {
        text.replacing(#/<\d+:\d+(?:[.:]\d+)?>/#, with: "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
