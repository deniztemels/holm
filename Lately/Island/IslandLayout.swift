import Foundation

/// Resting geometry of the island in one mode.
struct IslandLayout: Equatable {
    var width: Double
    var height: Double
    var cornerRadius: Double
    /// How far the shape flares out where it meets the top edge of the screen.
    var flare: Double

    static let panelSize = CGSize(width: 600, height: 340)

    var topWidth: Double { width + flare * 2 }

    init(width: Double, height: Double, cornerRadius: Double, flare: Double) {
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius
        self.flare = flare
    }

    init(mode: IslandMode, isHovering: Bool = false) {
        switch mode {
        case .idle:
            self.init(width: isHovering ? 90 : 78, height: isHovering ? 27 : 23, cornerRadius: 11, flare: 6)
        case .event(.volumeChanged), .event(.focusEnabled):
            self.init(width: 196, height: 36, cornerRadius: 17, flare: 9)
        case .event:
            self.init(width: 256, height: 52, cornerRadius: 22, flare: 10)
        case .expanded:
            self.init(width: 436, height: 188, cornerRadius: 32, flare: 14)
        case .detail(let detail):
            self.init(width: 320, height: detail.height, cornerRadius: 30, flare: 14)
        }
    }
}
