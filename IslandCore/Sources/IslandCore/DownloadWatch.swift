import Foundation

/// Notices finished downloads by the names in the folder. Every browser writes into a file with a name of its own first
/// and renames it at the end. Downloads of a few seconds say nothing, because the browser is still in front then.
public struct DownloadWatch: Equatable, Sendable {
    public static let patience = 3.0
    /// How long a finished file may take to turn up after the unfinished one is gone.
    static let grace = 3.0
    /// Firefox puts an empty file with the final name there before it starts.
    static let head = 10.0
    private static let endings = [".crdownload", ".download", ".part", ".opdownload"]

    private struct Unfinished: Equatable {
        var start: Date
        var before: Set<String>
        var end: Date?
    }

    private var unfinished: [String: Unfinished] = [:]
    /// When a file was seen for the first time. What lay there at the start has no date.
    private var arrivals: [String: Date] = [:]
    private var known: Set<String>

    /// What lies there at the start is no news. That includes downloads that were given up long ago.
    public init(names: some Sequence<String>, at now: Date) {
        known = Self.visible(names)
        for name in known where Self.isUnfinished(name) { unfinished[name] = Unfinished(start: now, before: known) }
    }

    /// Something ended, and the file has not turned up yet.
    public var isWaiting: Bool { unfinished.values.contains { $0.end != nil } }

    public static func isUnfinished(_ name: String) -> Bool { endings.contains { name.hasSuffix($0) } }

    /// The name that the file is going to have.
    public static func finalName(_ name: String) -> String {
        guard let ending = endings.first(where: { name.hasSuffix($0) }) else { return name }
        return String(name.dropLast(ending.count))
    }

    /// What to call it before it is complete. Chrome uses a word of its language and a number until the end if it does not trust the file,
    /// and that says nothing.
    public static func title(of name: String) -> String? {
        let title = finalName(name)
        return name.wholeMatch(of: /\S+ \d+\.crdownload/) == nil && !title.isEmpty ? title : nil
    }

    /// Returns the names of the files that are complete now.
    public mutating func finished(in names: some Sequence<String>, at now: Date) -> [String] {
        let current = Self.visible(names)
        let new = current.subtracting(known)
        known = current
        arrivals = arrivals.filter { current.contains($0.key) }
        for name in new { arrivals[name] = now }

        var gone = unfinished.keys.filter { unfinished[$0]?.end == nil && !current.contains($0) }.sorted()
        for name in new.filter(Self.isUnfinished).sorted() {
            // Chrome begins without a name and renames the file once it knows it.
            if gone.count == 1, let old = unfinished.removeValue(forKey: gone.removeFirst()) {
                unfinished[name] = old
            } else {
                let before = current.filter { name in arrivals[name].map { now.timeIntervalSince($0) > Self.head } ?? true }
                unfinished[name] = Unfinished(start: now, before: before)
            }
        }
        for name in gone { unfinished[name]?.end = now }

        var found: [String] = []
        for (name, download) in unfinished.sorted(by: { $0.key < $1.key }) {
            guard let end = download.end else { continue }
            if let file = file(of: name, before: download.before, in: current.subtracting(found)) {
                unfinished[name] = nil
                arrivals[file] = nil
                if end.timeIntervalSince(download.start) >= Self.patience { found.append(file) }
            } else if now.timeIntervalSince(end) >= Self.grace {
                // Cancelled.
                unfinished[name] = nil
            }
        }
        return found
    }

    /// Safari unpacks archives, so the name may be another one. Two candidates would be a guess.
    private func file(of name: String, before: Set<String>, in current: Set<String>) -> String? {
        let expected = Self.finalName(name)
        let candidates = current.subtracting(before).filter { !Self.isUnfinished($0) && arrivals[$0] != nil }
        if candidates.contains(expected) { return expected }
        return candidates.count == 1 ? candidates.first : nil
    }

    private static func visible(_ names: some Sequence<String>) -> Set<String> { Set(names.filter { !$0.hasPrefix(".") }) }
}

/// How far a download is, as its browser reports it.
public struct DownloadProgress: Equatable, Sendable {
    public var name: String
    public var start: Date
    /// In bytes.
    public var done: Int64
    /// Not every server says how much there is.
    public var total: Int64

    public init(name: String, start: Date, done: Int64, total: Int64) {
        self.name = name
        self.start = start
        self.done = done
        self.total = total
    }

    /// One line for all of them.
    public static func activity(for downloads: [DownloadProgress], at now: Date) -> Activity? {
        let shown = downloads.filter { $0.total > 0 && $0.done < $0.total && now.timeIntervalSince($0.start) >= DownloadWatch.patience }
        guard let first = shown.first else { return nil }
        let done = shown.reduce(0) { $0 + $1.done }, total = shown.reduce(0) { $0 + $1.total }
        let style = ByteCountFormatStyle(style: .file, locale: Locale(identifier: "en_US"))
        return Activity(
            id: "download", kind: .downloading, title: shown.count == 1 ? first.name : "\(shown.count) downloads",
            detail: "\(done.formatted(style)) of \(total.formatted(style))",
            // Never complete before the file is.
            badge: "\(min(Int(Double(done) / Double(total) * 100), 99))%"
        )
    }
}
