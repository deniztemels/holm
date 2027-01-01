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

    /// The copy under the pointer. A right click is about it.
    @ObservationIgnored var hovered: ClipboardItem?

    /// What was typed while the page is open.
    private(set) var query = ""

    /// What a search looks through. Made once for every copy, because each letter asks for all of them.
    @ObservationIgnored private var keys: [UUID: String] = [:]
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
            pinned.forEach(prepare)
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
        let front = NSWorkspace.shared.frontmostApplication
        history.add(ClipboardItem(content: content, parts: parts, source: front?.localizedName, app: front?.bundleIdentifier))
        if let item = history.items.first { prepare(item) }
        forgetTheRest()
    }

    /// Large pictures and long texts take a while, and the island must not wait for them.
    private func prepare(_ item: ClipboardItem) {
        let needsPreview = item.content == .image && previews[item.id] == nil
        Task {
            let (key, preview) = await Self.work(on: item, needsPreview: needsPreview)
            // It may be gone by now.
            guard history.all.contains(where: { $0.id == item.id }) else { return }
            keys[item.id] = key
            if let preview { previews[item.id] = preview.image }
        }
    }

    @concurrent private nonisolated static func work(on item: ClipboardItem, needsPreview: Bool) async -> (String, SendableImage?) {
        if case .files(let urls) = item.content, let url = urls.first { await FileIcon.prepare([url]) }
        if let app = item.app { _ = AppIcon.image(of: app) }
        let data = needsPreview ? ClipboardFormat.images.lazy.compactMap { item.parts.first?[$0] }.first : nil
        return (item.searchKey, data.flatMap(Thumbnail.image(from:)).map(SendableImage.init))
    }

    /// Nobody else holds the picture when it changes hands.
    private nonisolated struct SendableImage: @unchecked Sendable { var image: NSImage }

    private func key(of item: ClipboardItem) -> String {
        if let key = keys[item.id] { return key }
        let key = item.searchKey
        keys[item.id] = key
        return key
    }

    // MARK: Searching and pinning

    var found: [ClipboardItem] { history.matching(query, key: key) }

    /// Returns whether the key belongs to the search.
    func type(_ text: String) -> Bool {
        if text == "\u{7F}" {
            guard !query.isEmpty else { return false }
            query.removeLast()
            return true
        }
        guard !history.all.isEmpty, query.count < 60, text.isTyped else { return false }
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

    /// As it was copied last. It may have come again with another formatting while its row looked the same.
    func copy(_ id: UUID) {
        if let item = history.all.first(where: { $0.id == id }) { copy(item) }
    }

    func remove(_ item: ClipboardItem) {
        let wasPinned = history.isPinned(item.id)
        history.remove(item.id)
        if wasPinned { pins?.write(history.pinned) }
        forgetTheRest()
    }

    func removeAll() {
        history.removeAll()
        forgetTheRest()
    }

    private func forgetTheRest() {
        let left = Set(history.all.map(\.id))
        keys = keys.filter { left.contains($0.key) }
        if previews.keys.contains(where: { !left.contains($0) }) { previews = previews.filter { left.contains($0.key) } }
    }

    #if DEBUG
    func show(_ history: ClipboardHistory, previews: [UUID: NSImage] = [:], query: String = "") {
        state = .on
        self.query = query
        self.history = history
        self.previews = previews
        keys = [:]
        history.all.forEach(prepare)
        looks.cancel()
    }
    #endif
}
