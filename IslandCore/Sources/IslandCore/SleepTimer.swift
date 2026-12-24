import Foundation

/// When the music should stop by itself.
public enum SleepChoice: Hashable, Sendable {
    case minutes(Int)
    case endOfSong

    public static let all: [SleepChoice] = [.minutes(15), .minutes(30), .minutes(60), .endOfSong]
}

/// How the music gets quieter before it stops.
public enum SleepFade {
    public static let duration = 12.0
    public static let steps = 60

    /// From one to zero. Slow at first, so nobody notices the beginning.
    public static func level(at progress: Double) -> Double {
        let left = 1 - min(max(progress, 0), 1)
        return left * left * (3 - 2 * left)
    }
}

/// Finds the end of the song that plays. Players only tell that another one has begun, and then it is too late.
public struct SongEnd: Equatable, Sendable {
    public enum Step: Equatable, Sendable {
        case pause
        case wait(until: Date)
        /// It rests, or nobody knows how long it is.
        case idle
    }

    /// Enough to tell the player before it goes on.
    static let lead = 0.8

    private let song: String

    public init(song: String) { self.song = song }

    /// Called with every change. Another song means that this one is over, whatever the clock says:
    /// some players let two songs overlap, and Spotify does not tell when somebody moves its position.
    public func step(_ song: String, _ progress: TrackProgress?, at now: Date) -> Step {
        guard song == self.song else { return .pause }
        guard let progress, let end = progress.date(at: progress.duration - Self.lead) else { return .idle }
        return end <= now ? .pause : .wait(until: end)
    }
}
