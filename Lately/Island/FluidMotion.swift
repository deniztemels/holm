import AppKit
import SwiftUI

/// Drives the outline with springs that keep their speed when the target changes on the way.
@Observable
final class FluidMotion: NSObject {
    private(set) var width: SpringChannel
    private(set) var height: SpringChannel
    private(set) var gap: SpringChannel
    private(set) var topRadius: SpringChannel
    private(set) var cornerRadius: SpringChannel
    private(set) var coverSize: SpringChannel
    private(set) var coverInset: SpringChannel
    private(set) var coverTop: SpringChannel
    /// In hundredths, because a channel settles at a twentieth of a point.
    private(set) var split: SpringChannel

    @ObservationIgnored private var destination: IslandLayout
    @ObservationIgnored private var closedWidth: Double
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var lastTimestamp: Double?

    private static let channels: [ReferenceWritableKeyPath<FluidMotion, SpringChannel>] = [
        \.width, \.height, \.gap, \.topRadius, \.cornerRadius, \.coverSize, \.coverInset, \.coverTop, \.split
    ]

    init(layout: IslandLayout) {
        destination = layout
        closedWidth = layout.width
        width = SpringChannel(layout.width)
        height = SpringChannel(layout.height)
        gap = SpringChannel(layout.gap)
        topRadius = SpringChannel(layout.topRadius)
        cornerRadius = SpringChannel(layout.cornerRadius)
        coverSize = SpringChannel(layout.cover.size)
        coverInset = SpringChannel(layout.cover.inset)
        coverTop = SpringChannel(layout.cover.top)
        split = SpringChannel(layout.split * 100)
        super.init()
    }

    var shape: FluidIslandShape {
        FluidIslandShape(
            width: width.value, height: height.value, gap: max(gap.value, 0),
            topRadius: topRadius.value, cornerRadius: cornerRadius.value, split: split.value / 100, bubbleCenter: bubbleCenter
        )
    }

    /// Measured from the closed island. Tied to the moving edge, the bubble would stick out of a growing island like an ear.
    var bubbleCenter: Double { IslandLayout.bubbleCenter(width: closedWidth, split: split.value / 100) }

    /// Lower edge of the island, measured from the top of the screen.
    var bottom: Double { max(gap.value, 0) + height.value }

    /// A cover that fades out stays where it is instead of crossing the text that replaces it.
    func move(to layout: IslandLayout, movesCover: Bool) {
        var layout = layout
        if !movesCover { layout.cover = destination.cover }
        // A repeated request must not swap the springs of a movement in progress.
        guard layout != destination else { return }
        let isGrowing = layout.height > destination.height
        if layout.split > 0 { closedWidth = layout.width }
        destination = layout
        let spring = IslandMotion.outline(isGrowing: isGrowing)
        height.move(to: layout.height, spring: spring)
        width.move(to: layout.width, spring: spring)
        gap.move(to: layout.gap, spring: spring)
        // On the same spring as the outline, so the cover can never run into the edge.
        coverSize.move(to: layout.cover.size, spring: spring)
        coverInset.move(to: layout.cover.inset, spring: spring)
        coverTop.move(to: layout.cover.top, spring: spring)
        split.move(to: layout.split * 100, spring: layout.split > 0 ? Spring(duration: 0.55, bounce: 0.32) : Spring(duration: 0.3, bounce: 0))
        topRadius.move(to: layout.topRadius, spring: Spring(duration: isGrowing ? 0.3 : 0.42, bounce: 0))
        cornerRadius.move(to: layout.cornerRadius, spring: Spring(duration: 0.42, bounce: 0))
        if IslandMotion.reduceMotion {
            finish()
        } else {
            start()
        }
    }

    private func start() {
        guard displayLink == nil, let screen = NSScreen.screens.first else { return }
        lastTimestamp = nil
        let link = screen.displayLink(target: self, selector: #selector(step))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    @objc private func step(_ link: CADisplayLink) {
        // A long stall must not make the outline jump.
        let elapsed = min(link.targetTimestamp - (lastTimestamp ?? link.timestamp), 1 / 20)
        lastTimestamp = link.targetTimestamp
        for channel in Self.channels { self[keyPath: channel].advance(by: elapsed) }
        if Self.channels.allSatisfy({ self[keyPath: $0].isSettled }) { finish() }
    }

    private func finish() {
        for channel in Self.channels { self[keyPath: channel].finish() }
        displayLink?.invalidate()
        displayLink = nil
    }
}
