import AppKit
import IslandCore

@Observable
final class ShelfStore {
    private(set) var list = ShelfList() {
        didSet { if list != oldValue, isRestored { saving.once(after: 1) { [weak self] in self?.save() } } }
    }
    /// Files that were moved or deleted since they were put here.
    private(set) var missing: Set<URL> = []
    /// What a screenshot shows. A generic icon would make them all look the same.
    private(set) var previews: [URL: NSImage] = [:]
    /// What the last drop did, shown for a moment in the drop area.
    private(set) var receipt: String?

    /// What was just done with a file, shown in the place of its folder for a moment.
    private(set) var note: Note?

    struct Note: Equatable {
        var file: URL
        var text: String
        var isDone = false
    }

    /// The file under the pointer. The space bar previews it, and a right click is about it.
    @ObservationIgnored var hovered: URL?
    /// The same for a text.
    @ObservationIgnored var hoveredText: String?
    @ObservationIgnored private let board: NSPasteboard
    private let endOfNote = Schedule()
    /// Everything was just copied.
    private(set) var hasCopied = false
    private let endOfCopy = Schedule()

    /// Nothing is written before the old content was read.
    @ObservationIgnored private var isRestored = false
    @ObservationIgnored private let file: ShelfFile?
    private let saving = Schedule()

    /// Without a file it forgets everything at the end.
    init(board: NSPasteboard = .general, file: ShelfFile? = .standard) {
        self.board = board
        self.file = file
    }

    /// Brings back what was here when Holm was closed. The pictures of screenshots only if their folder may be read.
    func restore(readsScreenshots: Bool) async {
        guard let file, !isRestored else { return }
        let old = await file.read()
        list.restore(old)
        isRestored = true
        if list != old { save() }
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { file.writeNow(self.list) } }
        }
        await FileIcon.prepare(files)
        guard readsScreenshots else { return }
        for url in list.screenshots where previews[url] == nil {
            let preview = await Task.detached { Thumbnail.image(at: url).map(SendableImage.init) }.value
            if list.files.contains(url) { previews[url] = preview?.image }
        }
    }

    private func save() { file?.write(list) }

    var files: [URL] { list.files }
    var items: [ShelfItem] { list.items }
    /// Without the files that are gone.
    var present: [ShelfItem] { items.filter { $0.file.map { !missing.contains($0) } ?? true } }
    var canCopy: Bool { !present.isEmpty }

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
        guard let url = item.file else { return }
        previews[url] = nil
        if hovered == url { hovered = nil }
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
        board.clearContents()
        board.setString(text, forType: .string)
    }

    /// Everything at once: the files for the Finder or a message, and the links and texts as one text.
    func copyAll() {
        let files = files.filter { !missing.contains($0) }
        let text = ShelfItem.text(of: items)
        guard !files.isEmpty || text != nil else { return }
        board.clearContents()
        board.writeObjects(files.map { $0 as NSURL } + (text.map { [$0 as NSString] } ?? []))
        hasCopied = true
        endOfCopy.once(after: 1.4) { [weak self] in self?.hasCopied = false }
    }

    /// The words in a picture.
    func copyText(in url: URL) {
        // Reading takes a blink. Only the first time macOS has to load what it needs for it.
        tell(Note(file: url, text: "Reading…"), for: 30)
        Task {
            let text = await TextReader.text(in: url)
            if let text { copy(text) }
            tell(Note(file: url, text: text == nil ? "No text found" : "Text copied", isDone: text != nil), for: 2)
        }
    }

    // MARK: Making new files

    var pdfs: [URL] { files.filter { FileTools.isPDF($0) && !missing.contains($0) } }

    func makeSmaller(_ url: URL) {
        make(from: url, "Making it smaller…") { () async throws(FileTools.Failure) in try await FileTools.makeSmaller(url) } tell: { new in
            guard let old = FileTools.size(of: url), let size = FileTools.size(of: new) else { return "Smaller" }
            return NewFileName.comparison(new: size, old: old)
        }
    }

    func convertToJPEG(_ url: URL) {
        make(from: url, "Converting…") { () async throws(FileTools.Failure) in try await FileTools.convertToJPEG(url) } tell: { _ in "Converted" }
    }

    func combinePDFs(from url: URL) {
        let pdfs = pdfs
        make(from: url, "Combining…") { () async throws(FileTools.Failure) in try await FileTools.combine(pdfs) } tell: { _ in "\(pdfs.count) PDFs in one" }
    }

    /// The original stays, and what was made from it comes to the shelf as well.
    private func make(from url: URL, _ progress: String, work: @escaping () async throws(FileTools.Failure) -> URL, tell answer: @escaping (URL) -> String) {
        tell(Note(file: url, text: progress), for: 120)
        Task {
            do throws(FileTools.Failure) {
                let new = try await work()
                let rejected = list.add([.file(new)])
                await FileIcon.prepare([new])
                // On a full shelf nobody would find it.
                if rejected > 0 { showInFinder(new) }
                tell(Note(file: rejected > 0 ? url : new, text: answer(new), isDone: true), for: 5)
            } catch {
                tell(Note(file: url, text: error.text), for: 4)
            }
        }
    }

    private func tell(_ note: Note, for duration: Double) {
        self.note = note
        endOfNote.once(after: duration) { [weak self] in self?.note = nil }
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

private extension FileTools.Failure {
    var text: String {
        switch self {
        case .unreadable: "Could not be read"
        case .locked: "A PDF is locked"
        case .notSmaller: "Already small"
        case .notSaved: "Could not be saved beside it"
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
