import AppKit
import IslandCore

/// The last things that were copied. Off until the user turns it on and never logged. Only what the user pins is written to disk.
@Observable
final class ClipboardStore {
    enum State { case off, on, blocked }

    private(set) var state = State.off
    private(set) var history = ClipboardHistory()
    /// Small pictures for the rows, made once.
    private(set) var previews: [UUID: NSImage] = [:]
    /// Shows a check mark for a moment.
    private(set) var copied: UUID?

    /// What was typed while the page is open.
    private(set) var query = ""

    @ObservationIgnored private let board: NSPasteboard
    @ObservationIgnored private let pins: PinFile?
    @ObservationIgnored private var seen = 0
    private let looks = Schedule()
    private let confirmation = Schedule()

    /// Without `pins` nothing is read from or written to disk. Pictures use that.
    init(board: NSPasteboard = .general, pins: PinFile? = .standard) {
        self.board = board
        self.pins = pins
        if let pinned = pins?.read(), !pinned.isEmpty {
            history = ClipboardHistory(pinned: pinned)
            pinned.forEach { makePreview(of: $0) }
        }
        let center = NSWorkspace.shared.notificationCenter
        // Nobody copies anything while the screen is dark.
        center.listen(for: NSWorkspace.screensDidSleepNotification) { [weak self] in self?.looks.cancel() }
        center.listen(for: NSWorkspace.screensDidWakeNotification) { [weak self] in self?.poll() }
    }

    /// At launch, if it was on. Only looks at the counter, so macOS has nothing to ask about.
    func resume() {
        switch board.accessBehavior {
        case .ask, .alwaysDeny: state = .blocked
        default: begin()
        }
    }

    /// The user may have changed the answer of macOS in the meantime.
    func checkAgain() {
        if state == .blocked { resume() }
    }

    /// The user pressed the button, so macOS may ask now.
    func turnOn() {
        if board.accessBehavior != .alwaysAllow { _ = board.string(forType: .string) }
        switch board.accessBehavior {
        // Asked again for every single copy, which nobody would keep.
        case .ask, .alwaysDeny: state = .blocked
        default: begin()
        }
    }

    func turnOff() {
        state = .off
        looks.cancel()
        removeAll()
    }

    private func begin() {
        state = .on
        // What was copied before is not part of it.
        seen = board.changeCount
        poll()
    }

    /// macOS has no message for a new copy. Asking for a counter costs a few microseconds.
    private func poll() {
        looks.cancel()
        guard state == .on else { return }
        looks.every(1, tolerance: 0.5) { [weak self] in self?.look() }
    }

    func look() {
        guard state == .on, board.changeCount != seen else { return }
        seen = board.changeCount
        guard let objects = board.pasteboardItems, !objects.isEmpty, objects.count <= 100,
              !objects.contains(where: { ClipboardFormat.isSecret($0.types.map(\.rawValue)) }) else { return }
        let parts = objects.map { object in
            var part: [String: Data] = [:]
            for type in ClipboardFormat.wanted(from: object.types.map(\.rawValue)) { part[type] = object.data(forType: .init(type)) }
            return part
        }
        guard let content = ClipboardFormat.content(of: parts) else { return }
        history.add(ClipboardItem(content: content, parts: parts, source: NSWorkspace.shared.frontmostApplication?.localizedName))
        if let item = history.items.first { makePreview(of: item) }
        forgetPreviews()
    }

    private func makePreview(of item: ClipboardItem) {
        guard item.content == .image, previews[item.id] == nil, let part = item.parts.first else { return }
        previews[item.id] = ClipboardFormat.images.lazy.compactMap { part[$0] }.first.flatMap(Thumbnail.image(from:))
    }

    // MARK: Searching and pinning

    var found: [ClipboardItem] { history.matching(query) }

    /// Returns whether the key belongs to the search.
    func type(_ text: String) -> Bool {
        if text == "\u{7F}" {
            guard !query.isEmpty else { return false }
            query.removeLast()
            return true
        }
        guard !history.all.isEmpty, query.count < 60, !text.isEmpty,
              // Function keys come as private characters.
              text.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) && $0.properties.generalCategory != .privateUse }) else { return false }
        // A space alone finds nothing, and it scrolls or presses elsewhere.
        guard !query.isEmpty || !text.allSatisfy(\.isWhitespace) else { return false }
        query += text
        return true
    }

    /// Returns whether there was a search to end.
    @discardableResult
    func endSearch() -> Bool {
        guard !query.isEmpty else { return false }
        query = ""
        return true
    }

    func togglePin(_ item: ClipboardItem) {
        guard history.togglePin(item.id) else { return NSSound.beep() }
        pins?.write(history.pinned)
    }

    // MARK: Copying

    func copy(_ item: ClipboardItem) {
        board.clearContents()
        board.writeObjects(item.parts.map { part in
            let object = NSPasteboardItem()
            for (type, data) in part { object.setData(data, forType: .init(type)) }
            return object
        })
        // Its own copy is no news.
        seen = board.changeCount
        history.add(item)
        copied = item.id
        confirmation.once(after: 1.4) { [weak self] in self?.copied = nil }
    }

    func remove(_ item: ClipboardItem) {
        let wasPinned = history.isPinned(item.id)
        history.remove(item.id)
        if wasPinned { pins?.write(history.pinned) }
        forgetPreviews()
    }

    func removeAll() {
        history.removeAll()
        forgetPreviews()
    }

    private func forgetPreviews() {
        let left = Set(history.all.map(\.id))
        if previews.keys.contains(where: { !left.contains($0) }) { previews = previews.filter { left.contains($0.key) } }
    }

    #if DEBUG
    func show(_ history: ClipboardHistory, previews: [UUID: NSImage] = [:], query: String = "") {
        state = .on
        self.query = query
        self.history = history
        self.previews = previews
        looks.cancel()
    }
    #endif
}
