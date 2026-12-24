import AppKit
import Quartz

/// The preview of macOS for the files on the shelf. The arrow keys walk through all of them.
final class ShelfPreview: NSObject {
    static let shared = ShelfPreview()

    /// Called once the preview is gone, because a click on it gives it the keyboard.
    var onClose: (() -> Void)?

    private var files: [URL] = []
    private var first = 0
    /// Where a file is on screen, so its preview grows out of it.
    private let views = NSMapTable<NSURL, NSView>.strongToWeakObjects()
    private let closing = Schedule()

    private override init() {
        super.init()
        NotificationCenter.default.listen(for: NSWindow.didResignKeyNotification) { [weak self] in self?.checkClosed() }
    }

    var isVisible: Bool { QLPreviewPanel.sharedPreviewPanelExists() && QLPreviewPanel.shared().isVisible }

    func note(_ view: NSView, for url: URL) { views.setObject(view, forKey: url as NSURL) }

    /// The same key opens and closes it, as in the Finder.
    func toggle(_ url: URL, among files: [URL]) {
        guard !close() else { return }
        guard let index = files.firstIndex(of: url), let panel = QLPreviewPanel.shared() else { return }
        self.files = files
        first = index
        panel.updateController()
        panel.makeKeyAndOrderFront(nil)
        // Holm is never the active app, so its windows would stay behind the others.
        panel.orderFrontRegardless()
    }

    /// Returns whether there was one to close.
    func close() -> Bool {
        guard isVisible else { return false }
        QLPreviewPanel.shared().orderOut(nil)
        checkClosed()
        return true
    }

    /// The keyboard stays with the island while Holm is not the active app, so the island passes its keys on.
    func press(_ key: String) -> Bool {
        guard isVisible, let panel = QLPreviewPanel.shared() else { return false }
        switch key {
        case " ": return close()
        case "\u{F700}", "\u{F702}": panel.currentPreviewItemIndex = max(panel.currentPreviewItemIndex - 1, 0)
        case "\u{F701}", "\u{F703}": panel.currentPreviewItemIndex = min(panel.currentPreviewItemIndex + 1, files.count - 1)
        default: return false
        }
        return true
    }

    func takeControl() {
        guard let panel = QLPreviewPanel.shared() else { return }
        panel.dataSource = self
        panel.delegate = self
        panel.reloadData()
        panel.currentPreviewItemIndex = first
    }

    func giveControlBack() {
        guard let panel = QLPreviewPanel.shared() else { return }
        panel.dataSource = nil
        panel.delegate = nil
    }

    private func checkClosed() {
        guard QLPreviewPanel.sharedPreviewPanelExists() else { return }
        // It is still on screen while it shrinks.
        closing.once(after: 0.4) { [weak self] in
            guard let self, !isVisible, !files.isEmpty else { return }
            files = []
            onClose?()
        }
    }
}

extension ShelfPreview: @preconcurrency QLPreviewPanelDataSource, @preconcurrency QLPreviewPanelDelegate {
    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { files.count }

    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! {
        files.indices.contains(index) ? files[index] as NSURL : nil
    }

    func previewPanel(_ panel: QLPreviewPanel!, sourceFrameOnScreenFor item: (any QLPreviewItem)!) -> NSRect {
        guard let url = item.previewItemURL, let view = views.object(forKey: url as NSURL), let window = view.window else { return .zero }
        // The picture stands at the beginning of its row.
        return window.convertToScreen(view.convert(CGRect(x: 0, y: view.bounds.midY - 18, width: 36, height: 36), to: nil))
    }
}
