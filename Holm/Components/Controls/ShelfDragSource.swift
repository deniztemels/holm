import IslandCore
import SwiftUI

/// Lets something on the shelf be dragged to other apps. AppKit is used because SwiftUI cannot rule out a move.
struct ShelfDragSource: NSViewRepresentable {
    var item: ShelfItem
    /// The picture that follows the pointer. Without one it is the icon of the file.
    var preview: NSImage?
    var onClick: (() -> Void)?

    func makeNSView(context: Context) -> ShelfDragView { ShelfDragView() }

    func updateNSView(_ view: ShelfDragView, context: Context) {
        view.item = item
        if let url = item.file { ShelfPreview.shared.note(view, for: url) }
        view.preview = preview
        view.onClick = onClick
    }
}

final class ShelfDragView: NSView, NSDraggingSource {
    var item: ShelfItem?
    var preview: NSImage?
    var onClick: (() -> Void)?

    override func mouseDown(with event: NSEvent) {}

    /// Never arrives after a drag.
    override func mouseUp(with event: NSEvent) { onClick?() }

    override func mouseDragged(with event: NSEvent) {
        guard let item, let picture = picture(of: item) else { return }
        let dragged = NSDraggingItem(pasteboardWriter: item.pasteboardWriter)
        let point = convert(event.locationInWindow, from: nil)
        let size = preview.map { image in
            let scale = 72 / max(image.size.width, image.size.height, 1)
            return CGSize(width: image.size.width * scale, height: image.size.height * scale)
        } ?? (item.file == nil ? picture.size : CGSize(width: 32, height: 32))
        dragged.setDraggingFrame(CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), contents: picture)
        beginDraggingSession(with: [dragged], event: event, source: self)
    }

    private func picture(of item: ShelfItem) -> NSImage? {
        if let url = item.file { return preview ?? FileIcon.image(for: url) }
        let renderer = ImageRenderer(content: DragLabel(title: item.title))
        renderer.scale = window?.backingScaleFactor ?? 2
        return renderer.nsImage
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        // Copy only: the original must stay where the user keeps it.
        context == .outsideApplication ? .copy : []
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// A link or a text on its way.
private struct DragLabel: View {
    var title: String

    var body: some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold))
            .lineLimit(1)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(height: 28)
            .frame(maxWidth: 220)
            .fixedSize()
            .background(.black.opacity(0.85), in: .capsule)
    }
}

private extension ShelfItem {
    /// In the kind it came in.
    var pasteboardWriter: any NSPasteboardWriting {
        switch self {
        case .file(let url): return url as NSURL
        case .text(let text): return text as NSString
        case .link(let url, let title):
            let object = NSPasteboardItem()
            object.setString(url.absoluteString, forType: .URL)
            // Text fields take the address, and browsers also the name.
            object.setString(url.absoluteString, forType: .string)
            if let title { object.setString(title, forType: .init("public.url-name")) }
            return object
        }
    }
}
