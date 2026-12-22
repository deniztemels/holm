/// Tells new files in a folder from those that were there before.
public struct FolderWatch: Equatable, Sendable {
    private var known: Set<String>

    /// What lies there at the start is no news.
    public init(names: some Sequence<String>) { known = Set(names) }

    /// macOS writes a screenshot into a hidden file first and renames it when it is complete.
    public mutating func added(in names: some Sequence<String>) -> [String] {
        let current = Set(names)
        let new = current.subtracting(known).filter { !$0.hasPrefix(".") }
        known = current
        return new.sorted()
    }
}
