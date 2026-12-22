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
    /// The ring of a running timer travels the same way.
    private(set) var ring: CoverMotion
    /// How far a finger pushes the closed island in. In hundredths like the split, and never part of the layout, which decides about clicks.
    private(set) var press = SpringChannel(0)

    @ObservationIgnored private var destination: IslandLayout
    @ObservationIgnored private var closedWidth: Double
    /// A tall island comes down first. The bubble would otherwise tear off its side.
    @ObservationIgnored private var splitsWhenLow = false

    private static let lowHeight = 64.0
    private static let splitting = Spring(duration: 0.55, bounce: 0.32)
    @ObservationIgnored private var displayLink: CADisplayLink?
    /// The screen whose refresh drives the springs.
    @ObservationIgnored weak var screen: NSScreen?
    @ObservationIgnored private var lastTimestamp: Double?

    private static let channels: [ReferenceWritableKeyPath<FluidMotion, SpringChannel>] = [
        \.width, \.height, \.gap, \.topRadius, \.cornerRadius, \.split, \.press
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
        ring = CoverMotion(layout.ring)
        split = SpringChannel(layout.split * 100)
        super.init()
    }

    var shape: FluidIslandShape {
        FluidIslandShape(
            width: width.value * (1 - 0.07 * press.value / 100), height: height.value * (1 - 0.1 * press.value / 100), gap: max(gap.value, 0),
            topRadius: topRadius.value, cornerRadius: cornerRadius.value, split: split.value / 100, bubbleCenter: bubbleCenter
        )
    }

    /// Measured from the closed island. Tied to the moving edge, the bubble would stick out of a growing island like an ear.
    var bubbleCenter: Double { IslandLayout.bubbleCenter(width: closedWidth, split: split.value / 100) }

    /// Lower edge of the island, measured from the top of the screen.
    var bottom: Double { max(gap.value, 0) + height.value }

    /// Scale of what lies in the closed island.
    var pressScale: Double { 1 - 0.07 * press.value / 100 }

    func setPressed(_ isPressed: Bool) {
        guard !IslandMotion.reduceMotion else { return }
        press.move(to: isPressed ? 100 : 0, spring: isPressed ? Spring(duration: 0.18, bounce: 0) : Spring(duration: 0.45, bounce: 0.45))
        start()
    }

    enum CoverMove {
        /// Visible before and after: one cover that grows or shrinks on its way.
        case travels
        /// Fades in at its new place.
        case appears
        /// Fades out where it is.
        case stays
    }

    func move(to layout: IslandLayout, cover coverMove: CoverMove, ring ringMove: CoverMove) {
        let isGrowing = layout.height > destination.height
        let spring = IslandMotion.outline(isGrowing: isGrowing)
        // A repeated request must not swap the springs of a movement in progress.
        guard layout != destination || coverMove == .appears || ringMove == .appears else { return }
        let waits = layout.split > 0 && height.value > Self.lowHeight
        splitsWhenLow = waits
        cover = traveler(cover, coverMove, to: layout.cover, in: layout, waits: waits, spring: spring)
        ring = traveler(ring, ringMove, to: layout.ring, in: layout, waits: waits, spring: spring)
        if layout.split > 0 { closedWidth = layout.width }
        destination = layout
        // The view that was pressed may be gone before it can let go.
        press.move(to: 0, spring: spring)
        height.move(to: layout.height, spring: spring)
        width.move(to: layout.width, spring: spring)
        gap.move(to: layout.gap, spring: spring)
        split.move(to: waits ? 0 : layout.split * 100, spring: layout.split > 0 ? Self.splitting : Spring(duration: 0.3, bounce: 0))
        topRadius.move(to: layout.topRadius, spring: Spring(duration: isGrowing ? 0.3 : 0.42, bounce: 0))
        cornerRadius.move(to: layout.cornerRadius, spring: Spring(duration: 0.42, bounce: 0))
        if IslandMotion.reduceMotion {
            finish()
        } else {
            start()
        }
    }

    private func traveler(
        _ current: CoverMotion, _ move: CoverMove, to place: IslandLayout.CoverPlace, in layout: IslandLayout, waits: Bool, spring: Spring
    ) -> CoverMotion {
        let isInBubble = layout.split > 0 && place.center > layout.width / 2
        switch move {
        // On the same spring as the outline, so it can never run into the edge.
        case .travels:
            var place = place
            // Waits where the bubble will come out, and then leaves with it.
            if waits, isInBubble { place.center = IslandLayout.bubbleCenter(width: layout.width, split: 0) }
            current.move(to: place, spring: spring)
            return current
        case .appears: return CoverMotion(place, waitsForBubble: isInBubble)
        case .stays: return current
        }
    }

    private func start() {
        guard displayLink == nil, let screen = screen ?? NSScreen.screens.first else { return }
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
        ring.advance(by: elapsed)
        if splitsWhenLow, height.value < Self.lowHeight { splitOff() }
        if cover.isSettled, ring.isSettled, Self.channels.allSatisfy({ self[keyPath: $0].isSettled }) { finish() }
    }

    private func splitOff() {
        splitsWhenLow = false
        split.move(to: destination.split * 100, spring: Self.splitting)
        cover.follow(to: destination.cover.center, spring: Self.splitting)
        ring.follow(to: destination.ring.center, spring: Self.splitting)
    }

    private func finish() {
        if splitsWhenLow { splitOff() }
        for channel in Self.channels { self[keyPath: channel].finish() }
        cover.finish()
        ring.finish()
        displayLink?.invalidate()
        displayLink = nil
    }
}
