import Foundation
import IslandCore

/// Keeps the shelf while Holm is not running. Only references to files and the links and texts that somebody put there.
/// A bookmark finds a file again even after it was renamed or moved.
nonisolated final class ShelfFile: @unchecked Sendable {
    static let standard = ShelfFile(url: .applicationSupportDirectory.appending(path: "Holm/shelf.plist"))

    private struct Content: Codable {
        var list: ShelfList
        /// By the path of the file.
        var bookmarks: [String: Data]
    }

    private let url: URL
    /// A disk on the network may take its time, and the island must not wait for it.
    private let queue = DispatchQueue(label: "com.deniztemel.Lately.shelf", qos: .utility)
    /// Only the queue touches it.
    private var bookmarks: [String: Data] = [:]

    init(url: URL) { self.url = url }

    func read() async -> ShelfList {
        await withCheckedContinuation { continuation in
            queue.async { [self] in continuation.resume(returning: load()) }
        }
    }

    func write(_ list: ShelfList) { queue.async { [self] in save(list) } }

    /// Before Holm quits. What was already on its way is written as well.
    func writeNow(_ list: ShelfList) { queue.sync { save(list) } }

    private func load() -> ShelfList {
        guard let data = try? Data(contentsOf: url), let content = try? PropertyListDecoder().decode(Content.self, from: data) else { return ShelfList() }
        bookmarks = content.bookmarks
        var places: [URL: URL] = [:]
        for file in content.list.files {
            var isStale = false
            guard let bookmark = bookmarks[file.path(percentEncoded: false)],
                  // Without a word to the user, and without connecting to a disk that is away.
                  let place = try? URL(resolvingBookmarkData: bookmark, options: [.withoutUI, .withoutMounting], relativeTo: nil, bookmarkDataIsStale: &isStale) else { continue }
            places[file] = place.standardizedFileURL
        }
        return content.list.moved(places)
    }

    private func save(_ list: ShelfList) {
        guard !list.items.isEmpty else {
            bookmarks = [:]
            try? FileManager.default.removeItem(at: url)
            return
        }
        var kept: [String: Data] = [:]
        for file in list.files {
            let path = file.path(percentEncoded: false)
            // A file that is gone for now keeps the bookmark it had.
            kept[path] = bookmarks[path] ?? (try? file.bookmarkData(options: .minimalBookmark))
        }
        bookmarks = kept
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        guard let data = try? encoder.encode(Content(list: list, bookmarks: kept)) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
        // Nobody else on this Mac has to read it.
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path(percentEncoded: false))
    }
}
