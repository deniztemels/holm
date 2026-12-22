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
    /// In hundredths, because a channel settles at a twentieth of a point.
    private(set) var split: SpringChannel
    private(set) var cover: CoverMotion

    @ObservationIgnored private var destination: IslandLayout
    @ObservationIgnored private var closedWidth: Double
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var lastTimestamp: Double?

    private static let channels: [ReferenceWritableKeyPath<FluidMotion, SpringChannel>] = [
        \.width, \.height, \.gap, \.topRadius, \.cornerRadius, \.split
    ]

    init(layout: IslandLayout) {
        destination = layout
        closedWidth = layout.width
        width = SpringChannel(layout.width)
        height = SpringChannel(layout.height)
        gap = SpringChannel(layout.gap)
        topRadius = SpringChannel(layout.topRadius)
        cornerRadius = SpringChannel(layout.cornerRadius)
        cover = CoverMotion(layout.cover)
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

    enum CoverMove {
        /// Visible before and after: one cover that grows or shrinks on its way.
        case travels
        /// Fades in at its new place.
        case appears
        /// Fades out where it is.
        case stays
    }

    func move(to layout: IslandLayout, cover coverMove: CoverMove) {
        let isGrowing = layout.height > destination.height
        let spring = IslandMotion.outline(isGrowing: isGrowing)
        // A repeated request must not swap the springs of a movement in progress.
        guard layout != destination || coverMove == .appears else { return }
        switch coverMove {
        // On the same spring as the outline, so the cover can never run into the edge.
        case .travels: cover.move(to: layout.cover, spring: spring)
        case .appears: cover = CoverMotion(layout.cover)
        case .stays: break
        }
        if layout.split > 0 { closedWidth = layout.width }
        destination = layout
        height.move(to: layout.height, spring: spring)
        width.move(to: layout.width, spring: spring)
        gap.move(to: layout.gap, spring: spring)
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
        cover.advance(by: elapsed)
        if cover.isSettled, Self.channels.allSatisfy({ self[keyPath: $0].isSettled }) { finish() }
    }

    private func finish() {
        for channel in Self.channels { self[keyPath: channel].finish() }
        cover.finish()
        displayLink?.invalidate()
        displayLink = nil
    }
}
