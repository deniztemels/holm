import AppKit
import IslandCore

/// Where every line stands. Known before anything is drawn, so only the lines in sight have to be views.
struct LyricsMetrics {
    static let size = 28.0
    static let spacing = 18.0
    static let interlude = 31.0

    private(set) var tops: [Double] = []
    private(set) var heights: [Double] = []

    /// The words of one song are measured once. They are asked for with every line that begins.
    private static var last: (lyrics: Lyrics, width: Double, metrics: LyricsMetrics)?

    static func of(_ lyrics: Lyrics, width: Double) -> LyricsMetrics {
        if let last, last.width == width, last.lyrics == lyrics { return last.metrics }
        let metrics = LyricsMetrics(lyrics, width: width)
        last = (lyrics, width, metrics)
        return metrics
    }

    private init(_ lyrics: Lyrics, width: Double) {
        let style = NSMutableParagraphStyle()
        style.lineBreakStrategy = .standard
        let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: Self.size, weight: .bold), .paragraphStyle: style]
        var top = 0.0
        for line in lyrics.lines {
            let height = line.isInterlude ? Self.interlude : NSAttributedString(string: line.text, attributes: attributes)
                .boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading])
                .height.rounded(.up)
            tops.append(top)
            heights.append(height)
            top += height + Self.spacing
        }
    }

    /// Lines between two heights, measured like the tops.
    func lines(from upper: Double, to lower: Double) -> Range<Int> {
        let first = tops.indices.first { tops[$0] + heights[$0] > upper } ?? tops.endIndex
        let last = tops.lastIndex { $0 < lower }.map { $0 + 1 } ?? first
        return first..<max(first, last)
    }
}
