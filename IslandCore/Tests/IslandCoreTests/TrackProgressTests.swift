import Foundation
import Testing
@testable import IslandCore

struct TrackProgressTests {
    private let now = Date(timeIntervalSince1970: 1000)

    private func song(_ title: String = "A", player: MusicPlayer = .music, plays: Bool = true, position: Double? = nil) -> PlayerState {
        PlayerState(player: player, title: title, artist: "Band", isPlaying: plays, duration: 200, position: position)
    }

    @Test func readsLengthAndPosition() {
        let spotify = PlayerState(player: .spotify, userInfo: [
            "Player State": "Playing", "Name": "Song", "Duration": 251_000, "Playback Position": 26.5
        ])
        #expect(spotify?.duration == 251)
        #expect(spotify?.position == 26.5)
        let music = PlayerState(player: .music, userInfo: ["Player State": "Playing", "Name": "Song", "Total Time": 90_000])
        #expect(music?.duration == 90)
        #expect(music?.position == nil)
    }

    @Test func countsOnlyWhilePlayingAndStopsAtTheEnd() {
        let playing = TrackProgress(position: 10, duration: 200, isPlaying: true, at: now)
        #expect(playing.position(at: now + 5) == 15)
        #expect(playing.position(at: now + 500) == 200)
        #expect(playing.position(at: now - 5) == 10)
        let paused = TrackProgress(position: 10, duration: 200, isPlaying: false, at: now)
        #expect(paused.position(at: now + 5) == 10)
    }

    @Test func anUnknownPositionStaysUnknown() {
        #expect(TrackProgress.next(after: nil, from: nil, to: song(), at: now) == nil)
        #expect(TrackProgress.next(after: nil, from: song(player: .spotify), to: song("B"), at: now) == nil)
        #expect(TrackProgress.next(after: nil, from: song(), to: nil, at: now) == nil)
    }

    @Test func theNextTrackStartsAtZeroAndAPauseKeepsThePosition() {
        let first = TrackProgress.next(after: nil, from: song(), to: song("B"), at: now)
        #expect(first?.position(at: now + 3) == 3)
        let paused = TrackProgress.next(after: first, from: song("B"), to: song("B", plays: false), at: now + 3)
        #expect(paused?.position(at: now + 60) == 3)
        let reported = TrackProgress.next(after: paused, from: song("B", plays: false), to: song("B", position: 42), at: now + 60)
        #expect(reported?.position(at: now + 61) == 43)
    }

    @Test func followsAJumpThatOnlyMacOSReports() {
        let progress = TrackProgress(position: 10, duration: 200, isPlaying: true, at: now)
        #expect(progress.corrected(by: song(position: 150), current: song(), at: now + 5)?.position(at: now + 6) == 151)
        #expect(progress.corrected(by: song(position: 0), current: song(), at: now + 5)?.position(at: now + 5) == 0)
        // Only another clock, another song, or an old word from before the pause.
        #expect(progress.corrected(by: song(position: 15.9), current: song(), at: now + 5) == nil)
        #expect(progress.corrected(by: song("B", position: 150), current: song(), at: now + 5) == nil)
        #expect(progress.corrected(by: song(plays: false, position: 150), current: song(), at: now + 5) == nil)
        #expect(progress.corrected(by: song(plays: false, position: 150), current: song(plays: false), at: now + 5) == nil)
        #expect(progress.corrected(by: song(), current: song(), at: now + 5) == nil)
    }

    @Test func anOldReportDoesNotUndoASeek() {
        var progress = TrackProgress(position: 10, duration: 200, isPlaying: true, at: now)
        progress.seek(to: 100, at: now)
        // The player still names the old place, also in a message of its own.
        #expect(progress.corrected(by: song(position: 10.5), current: song(), at: now + 0.5) == nil)
        let paused = TrackProgress.next(after: progress, from: song(), to: song(plays: false, position: 10.5), at: now + 0.5)
        #expect(paused?.position(at: now + 9) == 100.5)
        #expect(paused?.isAhead(of: 10.6, at: now + 0.6) == true)
        // The new place counts at once, and after a while the player is right again.
        #expect(!progress.isAhead(of: 101, at: now + 0.5))
        #expect(progress.corrected(by: song(position: 12.5), current: song(), at: now + 2.5)?.position(at: now + 2.5) == 12.5)
        // Another song has nothing to do with it.
        #expect(TrackProgress.next(after: progress, from: song(), to: song("B", position: 3), at: now + 0.5)?.position(at: now + 0.5) == 3)
    }

    @Test func writesTimes() {
        #expect(TrackProgress.clock(26.9) == "0:26")
        #expect(TrackProgress.clock(3727) == "1:02:07")
    }

    @Test func knowsWhenAPlaceIsReached() {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        #expect(TrackProgress(position: 10, duration: 100, isPlaying: true, rate: 2, at: start).date(at: 30) == start + 10)
        #expect(TrackProgress(position: 10, duration: 100, isPlaying: false, at: start).date(at: 30) == nil)
    }
}
