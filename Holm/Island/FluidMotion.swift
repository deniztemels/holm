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
    private var bubble: SpringChannel
    private(set) var cover: CoverMotion
    /// How far a finger pushes the closed island in. In hundredths like the split, and never part of the layout, which decides about clicks.
    private(set) var press = SpringChannel(0)

    /// How far two fingers have moved the current page aside.
    private(set) var page = SpringChannel(0)
    /// How far they stretch the closed island, positive to the right.
    private(set) var pull = SpringChannel(0)
    /// How far a drop that is pulled out hangs below the island.
    private(set) var drop = SpringChannel(0)
    /// How far the open island is stretched downward.
    private(set) var stretch = SpringChannel(0)
    /// Where the island ended when the drop let go. From then on the island that opens catches up with it and swallows it.
    @ObservationIgnored private var tornAt: Double?
    /// While fingers hold the page, its height follows them and not a spring.
    @ObservationIgnored private var isDragging = false
    @ObservationIgnored var onSettle: (() -> Void)?

    @ObservationIgnored private var destination: IslandLayout
    /// The bubble keeps its distance when the island next to it says something longer.
    private var closedWidth: SpringChannel
    @ObservationIgnored private var isGrowing = false
    /// A tall island comes down first. The bubble would otherwise tear off its side.
    @ObservationIgnored private var splitsWhenLow = false

    private static let lowHeight = 64.0
    private static let splitting = Spring(duration: 0.55, bounce: 0.32)
    @ObservationIgnored private var displayLink: CADisplayLink?
    /// The screen whose refresh drives the springs.
    @ObservationIgnored weak var screen: NSScreen? {
        didSet {
            // The link of a screen that is gone never fires again, and the island would stop halfway.
            guard displayLink != nil else { return }
            stopLink()
            start()
        }
    }
    @ObservationIgnored private var lastTimestamp: Double?
    /// When the link last fired, or was made.
    @ObservationIgnored private var lastStep = 0.0

    private static let channels: [ReferenceWritableKeyPath<FluidMotion, SpringChannel>] = [
        \.width, \.closedWidth, \.height, \.gap, \.topRadius, \.cornerRadius, \.split, \.bubble, \.press, \.page, \.pull, \.drop, \.stretch
    ]

    init(layout: IslandLayout) {
        destination = layout
        closedWidth = SpringChannel(layout.width)
        width = SpringChannel(layout.width)
        height = SpringChannel(layout.height)
        gap = SpringChannel(layout.gap)
        topRadius = SpringChannel(layout.topRadius)
        cornerRadius = SpringChannel(layout.cornerRadius)
        cover = CoverMotion(layout.cover)
        split = SpringChannel(layout.split * 100)
        bubble = SpringChannel(layout.bubble)
        super.init()
    }

    var shape: FluidIslandShape {
        FluidIslandShape(
            width: width.value * pressScale + abs(pull.value), height: height.value * (1 - 0.1 * press.value / 100) + stretch.value, gap: max(gap.value, 0),
            topRadius: topRadius.value, cornerRadius: cornerRadius.value, split: split.value / 100, bubbleCenter: bubbleCenter,
            bubbleWidth: IslandLayout.Bubble.width(bubble.value, beside: closedWidth.value, split: split.value / 100),
            drop: drop.value == 0 ? 0 : max(drop.value + (tornAt.map { $0 - bottom } ?? 0), 0)
        )
    }

    /// Measured from the closed island. Tied to the moving edge, the bubble would stick out of a growing island like an ear.
    var bubbleCenter: Double { IslandLayout.Bubble.center(bubble.value, beside: closedWidth.value, split: split.value / 100) }

    /// Lower edge of the island, measured from the top of the screen.
    var bottom: Double { max(gap.value, 0) + height.value + stretch.value }

    /// Scale of what lies in the closed island.
    var pressScale: Double { 1 - 0.07 * press.value / 100 }

    func setPressed(_ isPressed: Bool) {
        guard !IslandMotion.reduceMotion else { return }
        press.move(to: isPressed ? 100 : 0, spring: isPressed ? Spring(duration: 0.18, bounce: 0) : Spring(duration: 0.45, bounce: 0.45))
        start()
    }

    /// The page and the height it needs at this point between two pages.
    func drag(page offset: Double, height newHeight: Double) {
        isDragging = true
        page = SpringChannel(offset)
        height = SpringChannel(newHeight)
    }

    /// The fingers let go. After a turn everything is measured from the new page, which lies `shift` away.
    func release(shift: Double, velocity: Double) {
        isDragging = false
        page = SpringChannel(page.value + shift, velocity: velocity)
        page.move(to: 0, spring: IslandMotion.paging)
        height.move(to: destination.height, spring: IslandMotion.paging)
        start()
    }

    /// Another page takes over in the middle of a drag.
    func dropPage() {
        isDragging = false
        page = SpringChannel(0)
    }

    func pull(to distance: Double) { pull = SpringChannel(distance) }

    func pullDrop(to reach: Double) {
        tornAt = nil
        drop = SpringChannel(reach)
        start()
    }

    /// Hangs on and swings back, or lets go and becomes the open island.
    func letGoOfDrop(tears: Bool) {
        guard drop.value != 0, tornAt == nil || drop.isAtRest else { return }
        tornAt = tears ? bottom : nil
        drop.move(to: 0, spring: tears ? Spring(duration: 0.5, bounce: 0) : Spring(duration: 0.4, bounce: 0.4))
        start()
    }

    func stretch(to reach: Double) { stretch = SpringChannel(reach) }

    /// Swings back, harder when the pull was long enough to change something.
    func letGoOfStretch(snaps: Bool) {
        guard stretch.value != 0, stretch.isAtRest else { return }
        stretch.move(to: 0, spring: snaps ? Spring(duration: 0.38, bounce: 0.5) : Spring(duration: 0.4, bounce: 0.2))
        start()
    }

    func letGoOfPull() {
        guard pull.value != 0 else { return }
        pull.move(to: 0, spring: Spring(duration: 0.45, bounce: 0.45))
        start()
    }

    enum CoverMove {
        /// Visible before and after: one cover that grows or shrinks on its way.
        case travels
        /// Fades in and grows with the island. At full size from the start, the island would only seem to uncover it.
        case appears
        /// Fades out, and shrinks with an island that closes.
        case leaves
    }

    func move(to layout: IslandLayout, cover coverMove: CoverMove) {
        // A repeated request must not swap the springs of a movement in progress.
        guard layout != destination || coverMove == .appears else { return }
        let changesState = layout.cornerRadius != destination.cornerRadius
        if isDragging, !changesState {
            destination = layout
            switch coverMove {
            case .travels: cover.move(to: layout.cover, spring: IslandMotion.paging); start()
            case .appears: cover = CoverMotion(layout.cover)
            case .leaves: break
            }
            return
        }
        if changesState {
            // Closing ends the drag, and the page finds its way back while it fades.
            isDragging = false
            if page.value != 0 { page.move(to: 0, spring: IslandMotion.paging) }
        }
        // Neither does a page that turns out a little taller or shorter than remembered. Every state has its own corners.
        if changesState {
            isGrowing = layout.height > height.value
        } else if height.isSettled, width.isSettled {
            isGrowing = layout.height > destination.height
        }
        let spring = IslandMotion.outline(isGrowing: isGrowing)
        let waits = layout.split > 0 && height.value > Self.lowHeight
        let isInBubble = layout.split > 0 && layout.cover.center > layout.width / 2
        splitsWhenLow = waits
        switch coverMove {
        // On the same spring as the outline, so the cover can never run into the edge.
        case .travels:
            var place = layout.cover
            // Waits where the bubble will come out, and then leaves with it.
            if waits, isInBubble { place.center = IslandLayout.Bubble.center(layout.bubble, beside: layout.width, split: 0) }
            cover.move(to: place, spring: spring)
        case .appears where isInBubble: cover = CoverMotion(layout.cover, waitsForBubble: true)
        case .appears:
            cover = CoverMotion(layout.coverPlace(atWidth: width.value))
            cover.move(to: layout.cover, spring: spring)
        case .leaves:
            if changesState, layout.width < destination.width { cover.move(to: destination.coverPlace(atWidth: layout.width), spring: spring) }
        }
        if layout.split > 0 {
            // Without a bubble there is nothing to move, only a place to start from.
            if split.value == 0 {
                closedWidth = SpringChannel(layout.width)
                bubble = SpringChannel(layout.bubble)
            } else {
                closedWidth.move(to: layout.width, spring: spring)
                bubble.move(to: layout.bubble, spring: spring)
            }
        }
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

    private func start() {
        // A link that has gone silent, for example because its screen fell asleep, makes room for a new one.
        if displayLink != nil, CACurrentMediaTime() - lastStep > 0.5 { stopLink() }
        guard displayLink == nil, let screen = screen ?? NSScreen.screens.first else { return }
        lastTimestamp = nil
        lastStep = CACurrentMediaTime()
        let link = screen.displayLink(target: self, selector: #selector(step))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func stopLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func step(_ link: CADisplayLink) {
        lastStep = CACurrentMediaTime()
        // A long stall must not make the outline jump.
        let elapsed = min(link.targetTimestamp - (lastTimestamp ?? link.timestamp), 1 / 20)
        lastTimestamp = link.targetTimestamp
        for channel in Self.channels where !self[keyPath: channel].isAtRest { self[keyPath: channel].advance(by: elapsed) }
        cover.advance(by: elapsed)
        if splitsWhenLow, height.value < Self.lowHeight { splitOff() }
        if cover.isSettled, Self.channels.allSatisfy({ self[keyPath: $0].isSettled }) { finish() }
    }

    private func splitOff() {
        splitsWhenLow = false
        split.move(to: destination.split * 100, spring: Self.splitting)
        cover.follow(to: destination.cover.center, spring: Self.splitting)
    }

    private func finish() {
        if splitsWhenLow { splitOff() }
        for channel in Self.channels where !self[keyPath: channel].isAtRest { self[keyPath: channel].finish() }
        cover.finish()
        stopLink()
        if !isDragging { onSettle?() }
    }
}
