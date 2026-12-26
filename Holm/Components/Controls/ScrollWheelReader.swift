import SwiftUI

/// Reports scroll wheel movement and leaves every other event to the views below.
struct ScrollWheelReader: NSViewRepresentable {
    /// Content goes where macOS moves it. A level instead rises with the fingers.
    var followsContent = false
    /// Set for content that lies on its side, so two fingers to the left and right move it and not the page. A line of a wheel is one step.
    var sidewaysStep: Double?
    var onScroll: (Double) -> Void

    func makeNSView(context: Context) -> ScrollWheelView { ScrollWheelView() }

    func updateNSView(_ view: ScrollWheelView, context: Context) {
        view.followsContent = followsContent
        view.sidewaysStep = sidewaysStep
        view.onScroll = onScroll
    }
}

final class ScrollWheelView: NSView {
    var followsContent = false
    var sidewaysStep: Double?
    var onScroll: ((Double) -> Void)?

    override func hitTest(_ point: NSPoint) -> NSView? {
        NSApp.currentEvent?.type == .scrollWheel ? super.hitTest(point) : nil
    }

    override func scrollWheel(with event: NSEvent) {
        if let sidewaysStep {
            let delta = abs(event.scrollingDeltaX) >= abs(event.scrollingDeltaY) ? event.scrollingDeltaX : event.scrollingDeltaY
            let points = event.hasPreciseScrollingDeltas ? delta : delta * sidewaysStep
            if points != 0 { onScroll?(points) }
            return
        }
        if followsContent {
            let points = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY : event.scrollingDeltaY * 16
            if points != 0 { onScroll?(points) }
            return
        }
        let isVertical = abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX)
        let delta = isVertical ? event.scrollingDeltaY : -event.scrollingDeltaX
        // Wheels report whole lines, trackpads report points.
        let points = event.hasPreciseScrollingDeltas ? delta : delta * 8
        // With natural scrolling the content follows the fingers; a level should rise with them.
        let direction = event.isDirectionInvertedFromDevice ? -1.0 : 1
        if points != 0 { onScroll?(points * direction) }
    }
}
