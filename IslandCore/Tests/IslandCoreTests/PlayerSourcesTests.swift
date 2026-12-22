import Foundation
import Testing
@testable import IslandCore

struct PlayerSourcesTests {
    private let now = Date(timeIntervalSince1970: 1000)
    private let spotify = MusicPlayer.spotify.rawValue

    private func song(plays: Bool = true, position: Double? = 10) -> PlayerState {
        PlayerState(player: .spotify, title: "Song", artist: "Band", isPlaying: plays, duration: 200, position: position)
    }

    private func video(_ title: String = "Clip", plays: Bool = true, position: Double = 0) -> PlayerState {
        PlayerState(app: "com.apple.Safari", title: title, artist: "", isPlaying: plays, duration: 60, position: position)
    }

    private func playing(_ plays: Bool = true) -> PlayerSources {
        var sources = PlayerSources()
        sources.report(from: spotify, song(plays: plays), progress: nil, at: now)
        return sources
    }

    @Test(arguments: [true, false]) func aSongReturnsWhenTheVideoIsGone(plays: Bool) {
        var sources = playing(plays)
        sources.reportSystem(video(), progress: nil, at: now + 5)
        #expect(sources.current?.app == "com.apple.Safari")
        sources.reportSystem(nil, progress: nil, at: now + 30)
        #expect(sources.current == song(plays: plays, position: plays ? 40 : 10))
    }

    @Test func macOSNamingSpotifyBringsTheSongBack() {
        var sources = playing()
        sources.reportSystem(video(), progress: nil, at: now)
        sources.reportSystem(song(), progress: nil, at: now + 1)
        #expect(sources.current?.app == spotify)
    }

    @Test func aPausedVideoGivesWayOnlyToMusicThatPlays() {
        var sources = playing()
        sources.reportSystem(video(), progress: nil, at: now)
        sources.reportSystem(video(plays: false), progress: nil, at: now + 1)
        #expect(sources.current?.app == spotify)
        sources = playing(false)
        sources.reportSystem(video(), progress: nil, at: now)
        sources.reportSystem(video(plays: false), progress: nil, at: now + 1)
        #expect(sources.current == video(plays: false))
    }

    @Test func aRunningVideoDoesNotTakeTheScreenBack() {
        var sources = PlayerSources()
        sources.reportSystem(video(), progress: nil, at: now)
        sources.report(from: spotify, song(), progress: nil, at: now + 1)
        sources.reportSystem(video(position: 9), progress: nil, at: now + 2)
        #expect(sources.current == song())
        sources.reportSystem(video("Next clip"), progress: nil, at: now + 3)
        #expect(sources.current?.title == "Next clip")
    }

    @Test func aJumpSurvivesTheVideo() {
        var sources = playing()
        let jumped = TrackProgress(position: 100, duration: 200, isPlaying: true, at: now)
        sources.reportSystem(video(), progress: jumped, at: now + 1)
        sources.reportSystem(nil, progress: nil, at: now + 5)
        #expect(sources.current?.position == 105)
    }

    @Test func musicThatAlreadyPlaysAtLaunchShows() {
        var sources = PlayerSources()
        var named = song()
        named.canSkip = false
        sources.reportSystem(named, progress: nil, at: now)
        // What macOS says about the buttons does not count for a player with controls of its own.
        #expect(sources.current == song())
        sources.reportSystem(song(plays: false), progress: nil, at: now + 1)
        #expect(sources.current?.isPlaying == false)
    }

    @Test func aLateWordFromMacOSRevivesNothing() {
        var stopped = playing()
        stopped.report(from: spotify, nil, progress: nil, at: now + 1)
        stopped.reportSystem(song(), progress: nil, at: now + 2)
        #expect(stopped.current == nil)
        var gone = PlayerSources()
        gone.reportSystem(song(), progress: nil, at: now)
        gone.quit(spotify, progress: nil, at: now + 1)
        gone.reportSystem(song(), progress: nil, at: now + 2)
        #expect(gone.current == nil)
    }

    @Test func aHiddenPlayerThatQuitsDoesNotReturn() {
        var sources = playing()
        sources.reportSystem(video(), progress: nil, at: now)
        sources.quit(spotify, progress: nil, at: now + 1)
        #expect(sources.current?.app == "com.apple.Safari")
        sources.quit("com.apple.Safari", progress: nil, at: now + 2)
        #expect(sources.current == nil)
    }
}
