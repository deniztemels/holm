import AppKit
import SwiftUI

/// Drives the outline with separate springs. The top edge trails the body, so the island
/// hangs from a thin neck while opening and is pulled back up through it while closing.
@Observable
final class FluidMotion: NSObject {
    private(set) var width: SpringChannel
    private(set) var topWidth: SpringChannel
    private(set) var height: SpringChannel
    private(set) var cornerRadius: SpringChannel

    @ObservationIgnored private var destination: IslandLayout
    @ObservationIgnored private var displayLink: CADisplayLink?
    @ObservationIgnored private var lastTimestamp: Double?

    init(layout: IslandLayout) {
        destination = layout
        width = SpringChannel(layout.width)
        topWidth = SpringChannel(layout.topWidth)
        height = SpringChannel(layout.height)
        cornerRadius = SpringChannel(layout.cornerRadius)
        super.init()
    }

    var shape: FluidIslandShape {
        FluidIslandShape(
            width: width.value,
            topWidth: topWidth.value,
            height: height.value,
            cornerRadius: roundedRadius,
            sag: min(max(height.velocity * 0.009, -7), 12)
        )
    }

    /// Speed pulls the corners toward a full droplet; they relax as the island comes to rest.
    private var roundedRadius: Double {
        let resting = cornerRadius.value
        let droplet = min(width.value, height.value) / 2
        let speed = min((abs(height.velocity) + abs(width.velocity) * 0.5) / 1500, 1)
        return resting + max(droplet - resting, 0) * speed
    }

    func move(to layout: IslandLayout) {
        // A repeated request must not swap the springs of a movement in progress.
        guard layout != destination else { return }
        let isGrowing = layout.height > destination.height
        destination = layout
        height.move(to: layout.height, spring: isGrowing ? Spring(duration: 0.46, bounce: 0.26) : Spring(duration: 0.44, bounce: 0.12))
        width.move(to: layout.width, spring: isGrowing ? Spring(duration: 0.56, bounce: 0.2) : Spring(duration: 0.4, bounce: 0.08))
        // The neck belongs to the big drop. On a short way it would only look like a dent.
        let neck = layout.height > 80 ? 0.95 : 0.5
        topWidth.move(to: layout.topWidth, spring: isGrowing ? Spring(duration: neck, bounce: 0) : Spring(duration: 0.24, bounce: 0))
        cornerRadius.move(to: layout.cornerRadius, spring: Spring(duration: 0.45, bounce: 0))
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
        width.advance(by: elapsed)
        topWidth.advance(by: elapsed)
        height.advance(by: elapsed)
        cornerRadius.advance(by: elapsed)
        if width.isSettled, topWidth.isSettled, height.isSettled, cornerRadius.isSettled { finish() }
    }

    private func finish() {
        width.finish()
        topWidth.finish()
        height.finish()
        cornerRadius.finish()
        displayLink?.invalidate()
        displayLink = nil
    }
}
