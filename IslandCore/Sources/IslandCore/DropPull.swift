/// The closed island hangs on the edge like a drop of water. Pulled down it gives way, and pulled far enough it lets go.
public enum DropPull {
    /// How far the pointer moves until the drop lets go.
    public static let tear = 74.0
    /// Below this it is still a click that shook a little.
    public static let start = 4.0
    static let limit = 120.0

    /// How far the drop hangs below the island. It becomes harder on the way.
    public static func reach(for distance: Double) -> Double {
        distance > start ? limit * (distance - start) / (distance - start + limit) : 0
    }

    public static func letsGo(at distance: Double) -> Bool { distance >= tear }

    /// How close the drop is to letting go, from zero to one.
    public static func tension(ofReach reach: Double) -> Double { min(max(reach / self.reach(for: tear), 0), 1) }
}
