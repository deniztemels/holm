import AppKit
import IslandCore

/// Takes what is dropped anywhere on the panel. Works below SwiftUI, which has no say in when the panel accepts events.
final class DropContainerView: NSView {
    var onEnter: (() -> Void)?
    var onExit: (() -> Void)?
    var onDrop: (([ShelfItem]) -> Void)?

    static let types: [NSPasteboard.PasteboardType] = [.fileURL, .URL, .string]

    init(content: NSView) {
        super.init(frame: content.frame)
        content.frame = bounds
        content.autoresizingMask = [.width, .height]
        addSubview(content)
        registerForDraggedTypes(Self.types)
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
        let board = sender.draggingPasteboard
        guard !ClipboardFormat.isSecret(board.types?.map(\.rawValue) ?? []) else { return false }
        let urls = board.readObjects(forClasses: [NSURL.self]) as? [URL] ?? []
        let items = ShelfItem.items(
            files: urls.filter(\.isFileURL), links: urls.filter { !$0.isFileURL },
            linkTitle: board.string(forType: .init("public.url-name")), text: board.string(forType: .string)
        )
        guard !items.isEmpty else { return false }
        onDrop?(items)
        return true
    }

    /// Never answers with a move, so the source keeps its file.
    private func operation(for sender: any NSDraggingInfo) -> NSDragOperation {
        // What is dragged off the shelf is on it already.
        guard sender.draggingSource as? ShelfDragView == nil else { return [] }
        let offered = sender.draggingSourceOperationMask
        return [.copy, .link, .generic].first { offered.contains($0) } ?? []
    }
}
