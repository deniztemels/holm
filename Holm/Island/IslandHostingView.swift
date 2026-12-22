import SwiftUI

/// Reports mouse movement even while the panel is not the key window.
final class IslandHostingView: NSHostingView<IslandView> {
    var onMouseMove: (() -> Void)?
    private var movementArea: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let movementArea { removeTrackingArea(movementArea) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseMoved, .activeAlways, .inVisibleRect],
            owner: self
        )
        addTrackingArea(area)
        movementArea = area
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        onMouseMove?()
    }
}
