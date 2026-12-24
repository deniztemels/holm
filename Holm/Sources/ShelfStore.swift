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

    /// The file under the pointer, which the space bar previews.
    @ObservationIgnored var hovered: URL?

    var files: [URL] { list.files }
    var items: [ShelfItem] { list.items }
    /// What can be sent to another device.
    var available: [URL] {
        items.compactMap { item in
            switch item {
            case .file(let url): missing.contains(url) ? nil : url
            case .link(let url, _): url
            case .text: nil
            }
        }
    }

    func add(_ new: [ShelfItem]) {
        let before = Set(items)
        let rejected = list.add(new)
        // A screenshot may have made room, so the number of items says nothing.
        let added = items.filter { !before.contains($0) }
        Task { [files] in await FileIcon.prepare(files) }
        receipt = if rejected > 0 {
            "Shelf is full, \(rejected) left out"
        } else if added.isEmpty {
            "Already on the shelf"
        } else {
            "\(ShelfItem.count(added)) on the shelf"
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
    func remove(_ item: ShelfItem) {
        list.remove(item)
        if let url = item.file { previews[url] = nil }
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

    func preview(_ file: URL) {
        ShelfPreview.shared.toggle(file, among: files.filter { !missing.contains($0) })
    }

    func open(_ link: URL) { NSWorkspace.shared.open(link) }

    func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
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

extension ShelfItem {
    static func count(_ items: [ShelfItem]) -> String {
        guard items.count == 1 else { return "\(items.count) \(items.allSatisfy { $0.file != nil } ? "files" : "items")" }
        return switch items[0] {
        case .file: "1 file"
        case .link: "1 link"
        case .text: "1 text"
        }
    }
}
