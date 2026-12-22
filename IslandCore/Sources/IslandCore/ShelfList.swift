import Foundation

/// References to files the user parked for later. Never touches the files themselves.
public struct ShelfList: Equatable, Sendable {
    public static let limit = 20

    public private(set) var files: [URL] = []

    public init() {}

    public var isFull: Bool { files.count >= Self.limit }

    /// Adds files that are not on the shelf yet and returns how many had to stay out.
    @discardableResult
    public mutating func add(_ urls: [URL]) -> Int {
        var rejected = 0
        for url in urls.filter(\.isFileURL).map(\.standardizedFileURL) where !files.contains(url) {
            if isFull { rejected += 1 } else { files.append(url) }
        }
        return rejected
    }

    public mutating func remove(_ url: URL) {
        files.removeAll { $0 == url.standardizedFileURL }
    }

    public mutating func removeAll() { files = [] }
}
