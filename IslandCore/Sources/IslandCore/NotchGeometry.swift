/// The camera housing of the screen that carries the menu bar.
public struct NotchGeometry: Equatable, Sendable {
    /// How far the closed island reaches out on each side of the notch for one symbol. As much room around it as above and below.
    public static let sideWidth = 32.0

    public var width: Double
    public var height: Double

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }

    /// Returns nothing for screens without a notch.
    public init?(screenWidth: Double, topInset: Double, leftArea: Double?, rightArea: Double?) {
        guard topInset > 0, let leftArea, let rightArea else { return nil }
        let width = screenWidth - leftArea - rightArea
        guard width > 0 else { return nil }
        self.init(width: width, height: topInset)
    }

    /// Reads a size such as `200x32`.
    public init?(_ text: String) {
        let parts = text.split(separator: "x").compactMap { Double($0) }
        guard parts.count == 2, parts[0] > 0, parts[1] > 0 else { return nil }
        self.init(width: parts[0], height: parts[1])
    }
}
