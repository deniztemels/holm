import SwiftUI

/// The path of one album cover. A cover that turns up somewhere else gets a new one,
/// so the old cover can fade where it was instead of flying across the text.
@Observable
final class CoverMotion {
    private(set) var size: SpringChannel
    private(set) var center: SpringChannel
    private(set) var top: SpringChannel

    init(_ place: IslandLayout.CoverPlace) {
        size = SpringChannel(place.size)
        center = SpringChannel(place.center)
        top = SpringChannel(place.top)
    }

    var isSettled: Bool { size.isSettled && center.isSettled && top.isSettled }

    func move(to place: IslandLayout.CoverPlace, spring: Spring) {
        size.move(to: place.size, spring: spring)
        center.move(to: place.center, spring: spring)
        top.move(to: place.top, spring: spring)
    }

    func advance(by time: Double) {
        size.advance(by: time)
        center.advance(by: time)
        top.advance(by: time)
    }

    func finish() {
        size.finish()
        center.finish()
        top.finish()
    }
}
