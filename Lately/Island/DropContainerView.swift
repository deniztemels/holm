import AppKit

/// Takes dropped files for the whole panel. Works below SwiftUI, which has no say in when the panel accepts events.
final class DropContainerView: NSView {
    var onEnter: (() -> Void)?
    var onExit: (() -> Void)?
    var onDrop: (([URL]) -> Void)?

    init(content: NSView) {
        super.init(frame: content.frame)
        content.frame = bounds
        content.autoresizingMask = [.width, .height]
        addSubview(content)
        registerForDraggedTypes([.fileURL])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        let operation = operation(for: sender)
        if operation != [] { onEnter?() }
        return operation
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation { operation(for: sender) }

    override func draggingExited(_ sender: (any NSDraggingInfo)?) { onExit?() }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        let options: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: options) as? [URL] ?? []
        guard !urls.isEmpty else { return false }
        onDrop?(urls)
        return true
    }

    /// Never answers with a move, so the source keeps its file.
    private func operation(for sender: any NSDraggingInfo) -> NSDragOperation {
        // Files dragged off the shelf are on it already.
        guard sender.draggingSource as? FileDragView == nil else { return [] }
        let offered = sender.draggingSourceOperationMask
        return [.copy, .link, .generic].first { offered.contains($0) } ?? []
    }
}
