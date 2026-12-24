import Foundation
import IslandCore

/// Lyrics of the current track from LRCLIB, a free database without accounts.
/// Asks only while the island shows the song, and only with the title and the artist.
@Observable
final class LyricsStore {
    enum Answer: Equatable { case found(Lyrics), none }

    struct Track: Hashable {
        var title: String
        var artist: String
        /// Tells recordings of the same song apart. Stays on this Mac.
        var duration: Double
    }

    /// The last songs, so going back needs no network.
    private static let limit = 30

    private var answers: [Track: Answer] = [:]
    /// The network did not answer. Forgotten with the next look, which asks again.
    private(set) var unreachable: Track?
    @ObservationIgnored private var order: [Track] = []
    @ObservationIgnored private let isLive: Bool
    @ObservationIgnored private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 8
        configuration.httpAdditionalHeaders = ["User-Agent": "lyrics-client/1.0"]
        return URLSession(configuration: configuration)
    }()

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    /// Only players of songs. A browser would send the names of videos.
    static func track(of state: PlayerState?) -> Track? {
        guard let state, state.player != nil, let duration = state.duration, duration > 0, !state.artist.isEmpty else { return nil }
        return Track(title: state.title, artist: state.artist, duration: duration)
    }

    /// Nothing while the answer is still on its way.
    func answer(for track: Track?) -> Answer? { track.flatMap { answers[$0] } }

    func lyrics(for track: Track?) -> Lyrics? {
        if case .found(let lyrics) = answer(for: track) { lyrics } else { nil }
    }

    func load(_ track: Track) async {
        guard isLive, answers[track] == nil else { return }
        unreachable = nil
        // Somebody may only be on the way to another song.
        try? await Task.sleep(for: .seconds(0.4))
        guard !Task.isCancelled else { return }
        let title = LyricsMatch.cleaned(track.title)
        do {
            var lyrics = await best(try records(["track_name": title, "artist_name": track.artist]), for: track)
            // Its search by fields wants the exact spelling, the other one does not.
            if lyrics == nil { lyrics = await best(try records(["q": "\(track.artist) \(title)"]), for: track) }
            remember(lyrics.map(Answer.found) ?? .none, for: track)
        } catch {
            if !Task.isCancelled { unreachable = track }
        }
    }

    private func records(_ query: [String: String]) async throws -> [LyricsMatch.Record] {
        var address = URLComponents(string: "https://lrclib.net/api/search")!
        address.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        // A plus sign would arrive as a space.
        address.percentEncodedQuery = address.percentEncodedQuery?.replacing("+", with: "%2B")
        let (data, response) = try await session.data(from: address.url!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode([LyricsMatch.Record].self, from: data)
    }

    /// Twenty songs full of words, away from the main thread.
    private func best(_ records: [LyricsMatch.Record], for track: Track) async -> Lyrics? {
        await Task.detached {
            LyricsMatch.best(among: records, title: track.title, artist: track.artist, duration: track.duration)
        }.value
    }

    private func remember(_ answer: Answer, for track: Track) {
        answers[track] = answer
        order.append(track)
        if order.count > Self.limit { answers[order.removeFirst()] = nil }
    }

    func forget() {
        answers = [:]
        order = []
    }

    #if DEBUG
    func show(_ lyrics: Lyrics?, for state: PlayerState) {
        Self.track(of: state).map { remember(lyrics.map(Answer.found) ?? .none, for: $0) }
    }
    #endif
}
