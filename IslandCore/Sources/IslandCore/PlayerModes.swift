/// How a player goes on after a song, and whether the user likes it. What a player does not tell stays empty.
public struct PlayerModes: Equatable, Sendable {
    public enum Repeat: Equatable, Sendable {
        case off, all, one

        /// Spotify only knows on and off from outside.
        public static func choices(for player: MusicPlayer) -> [Repeat] { player == .music ? [.off, .all, .one] : [.off, .all] }
    }

    public var isShuffling: Bool?
    public var repeats: Repeat?
    /// Only for the current song.
    public var isFavorite: Bool?

    /// Shuffled songs come in an order that nobody tells.
    public var keepsOrder: Bool { isShuffling == false && repeats != .one }

    public init(isShuffling: Bool? = nil, repeats: Repeat? = nil, isFavorite: Bool? = nil) {
        self.isShuffling = isShuffling
        self.repeats = repeats
        self.isFavorite = isFavorite
    }
}
