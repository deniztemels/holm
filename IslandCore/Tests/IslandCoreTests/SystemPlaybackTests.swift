import Foundation
import Testing
@testable import IslandCore

struct SystemPlaybackTests {
    private func read(_ text: String) -> SystemPlayback? { SystemPlayback(line: Data(text.utf8)) }

    @Test func readsAVideoInABrowser() throws {
        let line = #"{"playing":{"app":"com.apple.Safari","title":"Clip","artist":"Channel","isPlaying":true,"rate":1.5,"duration":60,"canSkip":false,"canSeek":true,"position":12}}"#
        guard case .playing(let state?) = read(line) else { Issue.record("no state"); return }
        #expect(state.app == "com.apple.Safari")
        #expect(state.player == nil)
        #expect(state.rate == 1.5)
        #expect(!state.canSkip)
        let now = Date(timeIntervalSince1970: 0)
        let progress = try #require(TrackProgress.next(after: nil, from: nil, to: state, at: now))
        #expect(progress.position(at: now + 10) == 27)
    }

    @Test func aLiveStreamHasNoLength() {
        let line = #"{"playing":{"app":"a","title":"Live","artist":"","isPlaying":true,"rate":1,"duration":null,"canSkip":false,"canSeek":false,"position":null}}"#
        guard case .playing(let state?) = read(line) else { Issue.record("no state"); return }
        #expect(state.duration == nil)
        #expect(TrackProgress.next(after: nil, from: nil, to: state, at: .now) == nil)
    }

    @Test func readsSilencePicturesAndDamage() {
        #expect(read(#"{"playing":null}"#) == .playing(nil))
        #expect(read(#"{"artwork":{"title":"Clip","data":"AQI="}}"#) == .artwork(title: "Clip", data: Data([1, 2])))
        #expect(read(#"{"artwork":{"title":"Clip","data":null}}"#) == .artwork(title: "Clip", data: nil))
        #expect(read("oops") == nil)
    }
}
