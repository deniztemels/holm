import AppKit
import IslandCore

@Observable
final class ShelfStore {
    private(set) var list = ShelfList()
    /// Files that were moved or deleted since they were put here.
    private(set) var missing: Set<URL> = []
    /// What the last drop did, shown for a moment in the drop area.
    private(set) var receipt: String?

    var files: [URL] { list.files }
    var available: [URL] { files.filter { !missing.contains($0) } }

    func add(_ urls: [URL]) {
        let before = files.count
        let rejected = list.add(urls)
        let added = files.count - before
        receipt = if rejected > 0 {
            "Shelf is full, \(rejected) left out"
        } else if added == 0 {
            "Already on the shelf"
        } else {
            added == 1 ? "1 file on the shelf" : "\(added) files on the shelf"
        }
    }

    func clearReceipt() { receipt = nil }

    /// Only forgets the reference. The file stays where it is.
    func remove(_ url: URL) { list.remove(url) }

    func removeAll() { list.removeAll() }

    func checkFiles() {
        let gone = Set(files.filter { !FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) })
        if gone != missing { missing = gone }
    }

    func showInFinder(_ url: URL) { NSWorkspace.shared.activateFileViewerSelecting([url]) }

    func sendWithAirDrop() {
        checkFiles()
        guard !available.isEmpty else { return }
        NSSharingService(named: .sendViaAirDrop)?.perform(withItems: available)
    }
}
