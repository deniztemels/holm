import Foundation

/// Chooses between Spotify and Music, which report for themselves, and the app that macOS names.
/// Remembers the one that is not on screen, because a player that goes on playing says nothing.
public struct PlayerSources: Sendable {
    public private(set) var current: PlayerState?
    private var own: PlayerState?
    private var ownProgress: TrackProgress?
    private var system: PlayerState?
    private var prefersSystem = false
    /// Until Spotify or Music speak for themselves, macOS says what they already play. Later its word may be older than theirs.
    private var isInformed = false

    public init() {}

    /// Spotify or Music said something. `progress` is what the screen shows, which may be newer than the last report.
    public mutating func report(from app: String, _ update: PlayerState?, progress: TrackProgress?, at now: Date) {
        isInformed = true
        hear(from: app, update, progress: progress, at: now)
    }

    private mutating func hear(from app: String, _ update: PlayerState?, progress: TrackProgress?, at now: Date) {
        keep(progress)
        let old = own
        own = PlayerState.next(after: own, app: app, update: update)
        ownProgress = TrackProgress.next(after: ownProgress, from: old, to: own, at: now)
        if update?.isPlaying == true { prefersSystem = false }
        choose(hasOwnReport: true, at: now)
    }

    /// macOS named another player, or none. Spotify and Music only count here until they report for themselves.
    public mutating func reportSystem(_ update: PlayerState?, progress: TrackProgress?, at now: Date) {
        if let update, let player = update.player, !isInformed {
            let seed = PlayerState(
                player: player, title: update.title, artist: update.artist, isPlaying: update.isPlaying,
                duration: update.duration, position: update.position
            )
            system = nil
            hear(from: update.app, seed, progress: progress, at: now)
            return
        }
        keep(progress)
        let old = system
        system = update?.player == nil ? update : nil
        // Only a start takes the screen, not every word about a video that already runs.
        if let system, system.isPlaying, old?.isPlaying != true || old?.isSameTrack(as: system) != true { prefersSystem = true }
        choose(hasOwnReport: false, at: now)
    }

    public mutating func quit(_ app: String, progress: TrackProgress?, at now: Date) {
        if MusicPlayer(rawValue: app) != nil { isInformed = true }
        if own?.app == app { report(from: app, nil, progress: progress, at: now) }
        if system?.app == app { reportSystem(nil, progress: progress, at: now) }
    }

    private mutating func keep(_ progress: TrackProgress?) {
        if let progress, current?.player != nil { ownProgress = progress }
    }

    private mutating func choose(hasOwnReport: Bool, at now: Date) {
        let (first, second) = prefersSystem ? (system, own) : (own, system)
        let choice = second?.isPlaying == true && first?.isPlaying != true ? second : first ?? second
        guard var choice, choice.player != nil else {
            current = choice
            return
        }
        let isOnScreen = current?.app == choice.app
        guard hasOwnReport || !isOnScreen else { return }
        // The position from the last report is old by the time the player comes back.
        if !isOnScreen { choice.position = ownProgress?.position(at: now) }
        current = choice
    }
}
