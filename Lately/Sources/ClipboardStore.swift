import AppKit
import ImageIO
import IslandCore

/// The last things that were copied. Off until the user turns it on, never written to disk and never logged.
@Observable
final class ClipboardStore {
    enum State { case off, on, blocked }

    private(set) var state = State.off
    private(set) var history = ClipboardHistory()
    /// Small pictures for the rows, made once.
    private(set) var previews: [UUID: NSImage] = [:]
    /// Shows a check mark for a moment.
    private(set) var copied: UUID?

    @ObservationIgnored private let board: NSPasteboard
    @ObservationIgnored private var seen = 0
    private let looks = Schedule()
    private let confirmation = Schedule()

    init(board: NSPasteboard = .general) {
        self.board = board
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
        if content == .image, let item = history.items.first, item.content == .image, previews[item.id] == nil {
            previews[item.id] = ClipboardFormat.images.lazy.compactMap { parts[0][$0] }.first.flatMap(Thumbnail.image(from:))
        }
        forgetPreviews()
    }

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
        history.remove(item.id)
        forgetPreviews()
    }

    func removeAll() {
        history.removeAll()
        previews = [:]
    }

    private func forgetPreviews() {
        let left = Set(history.items.map(\.id))
        if previews.keys.contains(where: { !left.contains($0) }) { previews = previews.filter { left.contains($0.key) } }
    }

    #if DEBUG
    func show(_ history: ClipboardHistory, previews: [UUID: NSImage] = [:]) {
        state = .on
        self.history = history
        self.previews = previews
        looks.cancel()
    }
    #endif
}

/// Reads a picture just large enough for a row, without decoding all of it.
nonisolated enum Thumbnail {
    static func image(from data: Data) -> NSImage? { CGImageSourceCreateWithData(data as CFData, nil).flatMap(image) }

    static func image(at url: URL) -> NSImage? { CGImageSourceCreateWithURL(url as CFURL, nil).flatMap(image) }

    private static func image(from source: CGImageSource) -> NSImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 160
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary).map { NSImage(cgImage: $0, size: .zero) }
    }
}
