import SwiftUI

/// Lets a file be dragged to other apps. AppKit is used because SwiftUI cannot rule out a move.
struct FileDragSource: NSViewRepresentable {
    var url: URL
    /// The picture that follows the pointer. Without one it is the icon of the file.
    var preview: NSImage?
    var onClick: (() -> Void)?

    func makeNSView(context: Context) -> FileDragView { FileDragView() }

    func updateNSView(_ view: FileDragView, context: Context) {
        view.url = url
        view.preview = preview
        view.onClick = onClick
    }
}

final class FileDragView: NSView, NSDraggingSource {
    var url: URL?
    var preview: NSImage?
    var onClick: (() -> Void)?

    override func mouseDown(with event: NSEvent) {}

    /// Never arrives after a drag.
    override func mouseUp(with event: NSEvent) { onClick?() }

    override func mouseDragged(with event: NSEvent) {
        guard let url else { return }
        let item = NSDraggingItem(pasteboardWriter: url as NSURL)
        let point = convert(event.locationInWindow, from: nil)
        let picture = preview ?? NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false))
        let size = preview.map { image in
            let scale = 72 / max(image.size.width, image.size.height, 1)
            return CGSize(width: image.size.width * scale, height: image.size.height * scale)
        } ?? CGSize(width: 32, height: 32)
        item.setDraggingFrame(CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), contents: picture)
        beginDraggingSession(with: [item], event: event, source: self)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        // Copy only: the original must stay where the user keeps it.
        context == .outsideApplication ? .copy : []
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
