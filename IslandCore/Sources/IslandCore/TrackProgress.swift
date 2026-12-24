import Foundation

/// Where a track stands. Players only speak on changes, so the time in between is counted here.
public struct TrackProgress: Equatable, Sendable {
    public var duration: Double
    public var isPlaying: Bool
    public var rate: Double
    private var position: Double
    private var date: Date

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

    public mutating func move(to position: Double, at now: Date) {
        self.position = min(max(position, 0), duration)
        date = now
    }

    /// macOS notices when somebody moves the position in Spotify, which Spotify itself does not tell.
    /// Its clock runs a little differently, so only a real jump counts.
    /// For a song that rests macOS still names the place where it last began to play.
    public func corrected(by state: PlayerState, current: PlayerState, at now: Date) -> TrackProgress? {
        guard state.app == current.app, state.isSameTrack(as: current), state.isPlaying, current.isPlaying,
              let reported = state.position, abs(reported - position(at: now)) > 1.5 else { return nil }
        var result = self
        result.move(to: reported, at: now)
        return result
    }

    /// Returns nothing while the position is unknown, because a guess would be wrong on screen.
    public static func next(after current: TrackProgress?, from old: PlayerState?, to new: PlayerState?, at now: Date) -> TrackProgress? {
        guard let new else { return nil }
        let isSameTrack = old?.isSameTrack(as: new) ?? false
        guard let duration = new.duration ?? (isSameTrack ? current?.duration : nil), duration > 0 else { return nil }
        let position: Double? = if let reported = new.position {
            reported
        } else if isSameTrack {
            current?.position(at: now)
        } else {
            // A track that follows another one in the same player starts at its beginning.
            old?.app == new.app && new.isPlaying ? 0 : nil
        }
        guard let position else { return nil }
        return TrackProgress(position: min(max(position, 0), duration), duration: duration, isPlaying: new.isPlaying, rate: new.rate, at: now)
    }

    /// Reads like `3:45`, or `1:02:07` for long recordings.
    public static func clock(_ seconds: Double) -> String {
        let total = Int(max(seconds, 0))
        let tail = String(format: "%02d", total % 60)
        return total < 3600 ? "\(total / 60):\(tail)" : "\(total / 3600):\(String(format: "%02d", total / 60 % 60)):\(tail)"
    }
}
