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
    /// Bundle identifier of the app that plays.
    public var app: String
    public var title: String
    public var artist: String
    public var isPlaying: Bool
    /// In seconds. Music leaves the position out.
    public var duration: Double?
    public var position: Double?
    /// A video may run faster than time.
    public var rate = 1.0
    public var canSkip = true
    public var canSeek = true

    /// Set for the players that Lately talks to directly.
    public var player: MusicPlayer? { MusicPlayer(rawValue: app) }

    public init(
        player: MusicPlayer, title: String, artist: String, isPlaying: Bool, duration: Double? = nil, position: Double? = nil
    ) {
        self.init(app: player.rawValue, title: title, artist: artist, isPlaying: isPlaying, duration: duration, position: position)
    }

    public init(app: String, title: String, artist: String, isPlaying: Bool, duration: Double? = nil, position: Double? = nil) {
        self.app = app
        self.title = title
        self.artist = artist
        self.isPlaying = isPlaying
        self.duration = duration
        self.position = position
    }

    /// Returns nothing when playback stopped or the message has no title.
    public init?(player: MusicPlayer, userInfo: [AnyHashable: Any]) {
        guard let state = userInfo["Player State"] as? String, state == "Playing" || state == "Paused",
              let title = userInfo["Name"] as? String, !title.isEmpty else { return nil }
        // Both players count the length in milliseconds and the position in seconds.
        let length = (userInfo[player == .spotify ? "Duration" : "Total Time"] as? NSNumber)?.doubleValue
        self.init(
            player: player, title: title, artist: userInfo["Artist"] as? String ?? "", isPlaying: state == "Playing",
            duration: length.map { $0 / 1000 }, position: (userInfo["Playback Position"] as? NSNumber)?.doubleValue
        )
    }

    public func isSameTrack(as other: PlayerState) -> Bool {
        app == other.app && title == other.title && artist == other.artist
    }

    /// Paused music needs no attention, so it is not an activity.
    public var activities: [Activity] {
        guard isPlaying else { return [] }
        return [Activity(id: "music", kind: .music, title: title, detail: artist, action: .togglePlayback)]
    }

    /// One player at a time. A player that pauses or stops only matters if it is the one on screen.
    public static func next(after current: PlayerState?, app: String, update: PlayerState?) -> PlayerState? {
        if let update, update.isPlaying { return update }
        return current == nil || current?.app == app ? update : current
    }
}
