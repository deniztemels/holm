import AppKit
import IslandCore

@Observable
final class ShelfStore {
    private(set) var list = ShelfList()
    /// Files that were moved or deleted since they were put here.
    private(set) var missing: Set<URL> = []
    /// What a screenshot shows. A generic icon would make them all look the same.
    private(set) var previews: [URL: NSImage] = [:]
    /// What the last drop did, shown for a moment in the drop area.
    private(set) var receipt: String?

    var files: [URL] { list.files }
    var available: [URL] { files.filter { !missing.contains($0) } }

    func add(_ urls: [URL]) {
        let before = Set(files)
        let rejected = list.add(urls)
        // A screenshot may have made room, so the number of files says nothing.
        let added = files.count { !before.contains($0) }
        Task { [files] in await FileIcon.prepare(files) }
        receipt = if rejected > 0 {
            "Shelf is full, \(rejected) left out"
        } else if added == 0 {
            "Already on the shelf"
        } else {
            added == 1 ? "1 file on the shelf" : "\(added) files on the shelf"
        }
    }

    func clearReceipt() { receipt = nil }

    /// Returns false if there is no room for it.
    func addScreenshot(_ url: URL) async -> Bool {
        let preview = await Task.detached { Thumbnail.image(at: url).map(SendableImage.init) }.value
        guard list.addScreenshot(url) else { return false }
        previews[url.standardizedFileURL] = preview?.image
        previews = previews.filter { list.files.contains($0.key) }
        return true
    }

    /// Only forgets the reference. The file stays where it is.
    func remove(_ url: URL) {
        list.remove(url)
        previews[url] = nil
    }

    func removeAll() {
        list.removeAll()
        previews = [:]
    }

    /// Nobody else holds the picture when it changes hands.
    private nonisolated struct SendableImage: @unchecked Sendable { var image: NSImage }

    /// A disk on the network may take its time to answer, and the island must not wait for it.
    func checkFiles() async {
        let files = files
        let gone = await Task.detached { Set(files.filter { !FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) }) }.value
        if gone != missing { missing = gone }
    }

    func showInFinder(_ url: URL) { NSWorkspace.shared.activateFileViewerSelecting([url]) }

    func sendWithAirDrop() {
        Task {
            await checkFiles()
            guard !available.isEmpty else { return }
            NSSharingService(named: .sendViaAirDrop)?.perform(withItems: available)
        }
    }
}
