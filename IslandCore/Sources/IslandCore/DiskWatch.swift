import Foundation

/// A disk that somebody connected and can take away again.
public struct Disk: Identifiable, Hashable, Sendable {
    public var url: URL
    public var name: String
    /// Bytes that are still free.
    public var free: Int64?

    public var id: URL { url }

    public init(url: URL, name: String, free: Int64? = nil) {
        self.url = url
        self.name = name
        self.free = free
    }

    /// The disk inside of the Mac and folders of a network are not meant.
    public static func isRemovable(isLocal: Bool, isInternal: Bool, isEjectable: Bool, isRemovable: Bool) -> Bool {
        isLocal && (!isInternal || isEjectable || isRemovable)
    }

    public var connected: Activity {
        Activity(
            id: "disk-\(url.path)", kind: .diskConnected, title: name,
            detail: free.map { "\($0.formatted(.byteCount(style: .file).locale(Locale(identifier: "en_US")))) free" } ?? "Connected",
            action: .eject(url)
        )
    }

    /// For one that takes its time.
    public var ejecting: Activity {
        Activity(id: "disk-\(url.path)", kind: .diskEjected, title: name, detail: "Ejecting…")
    }

    public func ejected(_ isDone: Bool) -> Activity {
        Activity(id: "disk-\(url.path)", kind: .diskEjected, title: name, detail: isDone ? "Safe to remove" : "Still in use", symbol: isDone ? nil : "exclamationmark.triangle.fill")
    }
}

/// Finds the disk that is new. Those that were there at launch are no news.
public struct DiskWatch: Sendable {
    private var known: Set<URL>?

    public init() {}

    public mutating func news(in disks: [Disk]) -> Disk? {
        defer { known = Set(disks.map(\.url)) }
        guard let known else { return nil }
        return disks.last { !known.contains($0.url) }
    }
}
