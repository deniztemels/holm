import Foundation

/// What the user parked for later. Of files it only knows where they are and never touches them.
public struct ShelfList: Equatable, Codable, Sendable {
    public static let limit = 20

    /// Screenshots come by themselves, so only this many of them stay.
    public static let screenshotLimit = 8

    public private(set) var items: [ShelfItem] = []
    /// Those that nobody put here by hand, oldest first. They make room for the others and never the other way around.
    public private(set) var screenshots: [URL] = []

    public init() {}

    public var files: [URL] { items.compactMap(\.file) }
    public var isFull: Bool { items.count >= Self.limit }

    /// Adds what is not on the shelf yet and returns how much had to stay out.
    @discardableResult
    public mutating func add(_ new: [ShelfItem]) -> Int {
        var rejected = 0
        for item in new where !items.contains(where: { $0.isSame(as: item) }) {
            if isFull, let oldest = screenshots.first { remove(.file(oldest)) }
            if isFull { rejected += 1 } else { items.append(item) }
        }
        return rejected
    }

    /// Returns false if the user's own things fill the shelf.
    public mutating func addScreenshot(_ url: URL) -> Bool {
        let url = url.standardizedFileURL
        guard url.isFileURL, !items.contains(.file(url)) else { return false }
        if screenshots.count >= Self.screenshotLimit || isFull, let oldest = screenshots.first { remove(.file(oldest)) }
        guard !isFull else { return false }
        items.append(.file(url))
        screenshots.append(url)
        return true
    }

    public mutating func remove(_ item: ShelfItem) {
        items.removeAll { $0 == item }
        screenshots.removeAll { .file($0) == item }
    }

    /// The same shelf after some files got another name or place. Two that turned out to be one stay one.
    public func moved(_ places: [URL: URL]) -> ShelfList {
        var new = ShelfList()
        for item in items {
            let item = item.file.flatMap { places[$0] }.map(ShelfItem.file) ?? item
            if !new.items.contains(item) { new.items.append(item) }
        }
        new.screenshots = screenshots.map { places[$0] ?? $0 }.filter { new.items.contains(.file($0)) }
        return new
    }

    /// What was there before comes first, and what came in the meantime follows.
    public mutating func restore(_ old: ShelfList) {
        let new = self
        self = old
        add(new.items.filter { $0.file.map { !new.screenshots.contains($0) } ?? true })
        new.screenshots.forEach { _ = addScreenshot($0) }
    }

    public mutating func removeAll() { self = ShelfList() }
}
