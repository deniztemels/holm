import Foundation
import Testing
@testable import IslandCore

struct PlayerStateTests {
    private func info(_ state: String, _ name: String = "Song") -> [AnyHashable: Any] {
        ["Player State": state, "Name": name, "Artist": "Band", "Duration": 1000]
    }

    @Test func readsAMessage() {
        let state = PlayerState(player: .spotify, userInfo: info("Playing"))
        #expect(state == PlayerState(player: .spotify, title: "Song", artist: "Band", isPlaying: true, duration: 1))
        #expect(state?.activities.first?.kind == .music)
        #expect(PlayerState(player: .music, userInfo: info("Paused"))?.activities.isEmpty == true)
    }

    @Test func stoppedOrDamagedMessagesMeanNoMusic() {
        #expect(PlayerState(player: .spotify, userInfo: info("Stopped")) == nil)
        #expect(PlayerState(player: .spotify, userInfo: info("Playing", "")) == nil)
        #expect(PlayerState(player: .spotify, userInfo: [:]) == nil)
        #expect(PlayerState(player: .spotify, userInfo: ["Player State": 3, "Name": 4]) == nil)
    }

    @Test func aPausedPlayerDoesNotReplaceTheOneThatPlays() {
        let spotify = PlayerState(player: .spotify, title: "A", artist: "", isPlaying: true)
        let paused = PlayerState(player: .music, title: "B", artist: "", isPlaying: false)
        let playing = PlayerState(player: .music, title: "B", artist: "", isPlaying: true)
        #expect(PlayerState.next(after: spotify, app: MusicPlayer.music.rawValue, update: paused) == spotify)
        #expect(PlayerState.next(after: spotify, app: MusicPlayer.music.rawValue, update: nil) == spotify)
        #expect(PlayerState.next(after: spotify, app: MusicPlayer.music.rawValue, update: playing) == playing)
        #expect(PlayerState.next(after: spotify, app: MusicPlayer.spotify.rawValue, update: nil) == nil)
        #expect(PlayerState.next(after: nil, app: MusicPlayer.music.rawValue, update: paused) == paused)
    }
}
