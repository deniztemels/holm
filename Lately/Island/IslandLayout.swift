import Foundation

/// Geometry of the island in one mode. The panel uses it for hit testing, the view for drawing.
struct IslandLayout: Equatable {
    var width: Double
    var height: Double
    var cornerRadius: Double
    /// Height of the solid black area. Everything below it is Liquid Glass.
    var blackHeight: Double

    static let topInset = 2.0
    static let panelSize = CGSize(width: 520, height: 640)

    init(width: Double, height: Double, cornerRadius: Double, blackHeight: Double? = nil) {
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius
        self.blackHeight = blackHeight ?? height
    }

    init(mode: IslandMode) {
        switch mode {
        case .idle:
            self.init(width: 190, height: 26, cornerRadius: 13)
        case .event(.volumeChanged), .event(.focusEnabled):
            self.init(width: 270, height: 40, cornerRadius: 20)
        case .event:
            self.init(width: 350, height: 64, cornerRadius: 26)
        case .expanded:
            self.init(width: 400, height: 512, cornerRadius: 34, blackHeight: 162)
        case .detail(let detail):
            self.init(width: 400, height: detail.height, cornerRadius: 34, blackHeight: 52)
        }
    }
}
