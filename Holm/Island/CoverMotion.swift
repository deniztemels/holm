import SwiftUI

/// The path of one album cover. A cover that turns up somewhere else gets a new one,
/// so the old cover can fade where it was instead of flying across the text.
@Observable
final class CoverMotion {
    private(set) var size: SpringChannel
    private(set) var center: SpringChannel
    private(set) var top: SpringChannel

    /// Fades in with the bubble it rests in. Earlier the bubble is still part of the island, and its edge would cut the cover.
    private(set) var waitsForBubble: Bool

    private static let channels: [ReferenceWritableKeyPath<CoverMotion, SpringChannel>] = [\.size, \.center, \.top]

    init(_ place: IslandLayout.CoverPlace, waitsForBubble: Bool = false) {
        self.waitsForBubble = waitsForBubble
        size = SpringChannel(place.size)
        center = SpringChannel(place.center)
        top = SpringChannel(place.top)
    }

    var isSettled: Bool { size.isSettled && center.isSettled && top.isSettled }

    func move(to place: IslandLayout.CoverPlace, spring: Spring) {
        waitsForBubble = false
        size.move(to: place.size, spring: spring)
        center.move(to: place.center, spring: spring)
        top.move(to: place.top, spring: spring)
    }

    /// Leaves with the bubble that carries it.
    func follow(to center: Double, spring: Spring) {
        guard !waitsForBubble else { return }
        self.center.move(to: center, spring: spring)
    }

    func advance(by time: Double) {
        for channel in Self.channels where !self[keyPath: channel].isAtRest { self[keyPath: channel].advance(by: time) }
    }

    func finish() {
        for channel in Self.channels where !self[keyPath: channel].isAtRest { self[keyPath: channel].finish() }
    }
}
