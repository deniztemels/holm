import Foundation

/// Where a track stands. Players only speak on changes, so the time in between is counted here.
public struct TrackProgress: Equatable, Sendable {
    public var duration: Double
    public var isPlaying: Bool
    public var rate: Double
    private var position: Double
    private var date: Date
    /// When somebody chose a place in the track.
    private var sought: Date?
    /// A player goes on naming the old place for a moment after that.
    private static let obeying = 2.0
    /// Its clock runs a little differently, so only a real jump counts.
    private static let tolerance = 1.5

    public init(position: Double, duration: Double, isPlaying: Bool, rate: Double = 1, at date: Date) {
        self.position = position
        self.duration = duration
        self.isPlaying = isPlaying
        self.rate = rate
        self.date = date
    }

    public func position(at now: Date) -> Double {
        let elapsed = isPlaying ? max(now.timeIntervalSince(date), 0) : 0
        return min(max(position + elapsed * rate, 0), duration)
    }

    /// When the track will be there. Nothing while it rests.
    public func date(at position: Double) -> Date? {
        isPlaying && rate > 0 ? date.addingTimeInterval((position - self.position) / rate) : nil
    }

    /// Somebody chose this place. Reports from elsewhere are older than that for a moment.
    public mutating func seek(to position: Double, at now: Date) {
        move(to: position, at: now)
        sought = now
    }

    private mutating func move(to position: Double, at now: Date) {
        self.position = min(max(position, 0), duration)
        date = now
    }

    /// The player has not heard yet that somebody chose another place.
    public func isAhead(of reported: Double, at now: Date) -> Bool {
        guard let sought, (0..<Self.obeying).contains(now.timeIntervalSince(sought)) else { return false }
        return abs(reported - position(at: now)) > Self.tolerance
    }

    /// macOS notices when somebody moves the position in Spotify, which Spotify itself does not tell.
    /// For a song that rests macOS still names the place where it last began to play.
    public func corrected(by state: PlayerState, current: PlayerState, at now: Date) -> TrackProgress? {
        guard state.app == current.app, state.isSameTrack(as: current), state.isPlaying, current.isPlaying,
              let reported = state.position, abs(reported - position(at: now)) > Self.tolerance, !isAhead(of: reported, at: now) else { return nil }
        var result = self
        result.move(to: reported, at: now)
        return result
    }

    /// Returns nothing while the position is unknown, because a guess would be wrong on screen.
    public static func next(after current: TrackProgress?, from old: PlayerState?, to new: PlayerState?, at now: Date) -> TrackProgress? {
        guard let new else { return nil }
        let isSameTrack = old?.isSameTrack(as: new) ?? false
        guard let duration = new.duration ?? (isSameTrack ? current?.duration : nil), duration > 0 else { return nil }
        let known = isSameTrack ? current : nil
        let position: Double? = if let reported = new.position, known?.isAhead(of: reported, at: now) != true {
            reported
        } else if isSameTrack {
            current?.position(at: now)
        } else {
            // A track that follows another one in the same player starts at its beginning.
            old?.app == new.app && new.isPlaying ? 0 : nil
        }
        guard let position else { return nil }
        var result = TrackProgress(position: min(max(position, 0), duration), duration: duration, isPlaying: new.isPlaying, rate: new.rate, at: now)
        result.sought = known?.sought
        return result
    }

    /// Reads like `3:45`, or `1:02:07` for long recordings.
    public static func clock(_ seconds: Double) -> String {
        let total = Int(max(seconds, 0))
        let tail = String(format: "%02d", total % 60)
        return total < 3600 ? "\(total / 60):\(tail)" : "\(total / 3600):\(String(format: "%02d", total / 60 % 60)):\(tail)"
    }
}
