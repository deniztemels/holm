import Foundation

/// The players that announce every change to all apps.
public enum MusicPlayer: String, CaseIterable, Sendable {
    case spotify = "com.spotify.client"
    case music = "com.apple.Music"

    /// The name of the distributed notification. Receiving it needs no permission.
    public var notificationName: String {
        switch self {
        case .spotify: "com.spotify.client.PlaybackStateChanged"
        case .music: "com.apple.Music.playerInfo"
        }
    }
}

/// What a player said last.
public struct PlayerState: Equatable, Sendable {
    public var player: MusicPlayer
    public var title: String
    public var artist: String
    public var isPlaying: Bool

    public init(player: MusicPlayer, title: String, artist: String, isPlaying: Bool) {
        self.player = player
        self.title = title
        self.artist = artist
        self.isPlaying = isPlaying
    }

    /// Returns nothing when playback stopped or the message has no title.
    public init?(player: MusicPlayer, userInfo: [AnyHashable: Any]) {
        guard let state = userInfo["Player State"] as? String, state == "Playing" || state == "Paused",
              let title = userInfo["Name"] as? String, !title.isEmpty else { return nil }
        self.init(player: player, title: title, artist: userInfo["Artist"] as? String ?? "", isPlaying: state == "Playing")
    }

    /// Paused music needs no attention, so it is not an activity.
    public var activities: [Activity] {
        guard isPlaying else { return [] }
        return [Activity(id: "music", kind: .music, title: title, detail: artist, action: .togglePlayback)]
    }

    /// One player at a time. A player that pauses or stops only matters if it is the one on screen.
    public static func next(after current: PlayerState?, player: MusicPlayer, update: PlayerState?) -> PlayerState? {
        if let update, update.isPlaying { return update }
        return current == nil || current?.player == player ? update : current
    }
}
