import SwiftUI

/// Lets a file be dragged to other apps. AppKit is used because SwiftUI cannot rule out a move.
struct FileDragSource: NSViewRepresentable {
    var url: URL

    func makeNSView(context: Context) -> FileDragView { FileDragView() }

    func updateNSView(_ view: FileDragView, context: Context) { view.url = url }
}

final class FileDragView: NSView, NSDraggingSource {
    var url: URL?

    override func mouseDown(with event: NSEvent) {}

    override func mouseDragged(with event: NSEvent) {
        guard let url else { return }
        let item = NSDraggingItem(pasteboardWriter: url as NSURL)
        let point = convert(event.locationInWindow, from: nil)
        item.setDraggingFrame(
            CGRect(x: point.x - 16, y: point.y - 16, width: 32, height: 32),
            contents: NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false))
        )
        beginDraggingSession(with: [item], event: event, source: self)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        // Copy only: the original must stay where the user keeps it.
        context == .outsideApplication ? .copy : []
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
