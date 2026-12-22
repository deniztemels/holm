import Foundation

/// References to files the user parked for later. Never touches the files themselves.
public struct ShelfList: Equatable, Sendable {
    public static let limit = 20

    /// Screenshots come by themselves, so only this many of them stay.
    public static let screenshotLimit = 8

    public private(set) var files: [URL] = []
    /// Those that nobody put here by hand, oldest first. They make room for the others and never the other way around.
    public private(set) var screenshots: [URL] = []

    public init() {}

    public var isFull: Bool { files.count >= Self.limit }

    /// Adds files that are not on the shelf yet and returns how many had to stay out.
    @discardableResult
    public mutating func add(_ urls: [URL]) -> Int {
        var rejected = 0
        for url in urls.filter(\.isFileURL).map(\.standardizedFileURL) where !files.contains(url) {
            if isFull, let oldest = screenshots.first { remove(oldest) }
            if isFull { rejected += 1 } else { files.append(url) }
        }
        return rejected
    }

    /// Returns false if the user's own files fill the shelf.
    public mutating func addScreenshot(_ url: URL) -> Bool {
        let url = url.standardizedFileURL
        guard url.isFileURL, !files.contains(url) else { return false }
        if screenshots.count >= Self.screenshotLimit || isFull, let oldest = screenshots.first { remove(oldest) }
        guard !isFull else { return false }
        files.append(url)
        screenshots.append(url)
        return true
    }

    public mutating func remove(_ url: URL) {
        files.removeAll { $0 == url.standardizedFileURL }
        screenshots.removeAll { $0 == url.standardizedFileURL }
    }

    public mutating func removeAll() { self = ShelfList() }
}
