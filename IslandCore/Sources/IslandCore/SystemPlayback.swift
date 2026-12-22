import Foundation

/// One line from the helper that watches what macOS itself calls "now playing".
public enum SystemPlayback: Equatable, Sendable {
    case playing(PlayerState?)
    /// A picture belongs to a title, because it arrives later than the title.
    case artwork(title: String, data: Data?)

    /// Returns nothing for a damaged line.
    public init?(line: Data) {
        guard let message = try? JSONDecoder().decode(Message.self, from: line) else { return nil }
        if let artwork = message.artwork {
            self = .artwork(title: artwork.title, data: artwork.data)
        } else {
            self = .playing(message.playing?.state)
        }
    }

    private struct Message: Decodable {
        var playing: Playing?
        var artwork: Artwork?
    }

    private struct Artwork: Decodable {
        var title: String
        var data: Data?
    }

    private struct Playing: Decodable {
        var app: String
        var title: String
        var artist: String
        var isPlaying: Bool
        var rate: Double
        var duration: Double?
        var position: Double?
        var canSkip: Bool
        var canSeek: Bool

        var state: PlayerState? {
            guard !app.isEmpty, !title.isEmpty else { return nil }
            var state = PlayerState(app: app, title: title, artist: artist, isPlaying: isPlaying, duration: duration, position: position)
            state.rate = rate > 0 ? rate : 1
            state.canSkip = canSkip
            state.canSeek = canSeek
            return state
        }
    }
}
