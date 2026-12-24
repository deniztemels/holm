import Foundation
import Testing
@testable import IslandCore

/// All words here are made up.
struct LyricsTests {
    @Test func readsLinesInTheOrderOfTheirTimes() throws {
        let lyrics = try #require(Lyrics(lrc: "[ar: Nobody]\n[00:04.50]  First   light \n[01:02]Third one\n[00:09.25] Second one\nno time"))
        #expect(lyrics.lines.map(\.text) == ["First light", "Second one", "Third one"])
        #expect(lyrics.lines.map(\.start) == [4.5, 9.25, 62])
        #expect(lyrics.lines.map(\.id) == [0, 1, 2])
    }

    @Test func aRepeatedLineHasAllItsTimesInFront() throws {
        let lyrics = try #require(Lyrics(lrc: "[00:03.00][00:07.00]Again\n[00:05.00]Between"))
        #expect(lyrics.lines.map(\.text) == ["Again", "Between", "Again"])
    }

    @Test func timesOfWordsAndTheOffsetAreUnderstood() throws {
        let lyrics = try #require(Lyrics(lrc: "[offset:+500]\n[00:02.00]<00:02.00>Every <00:02.40>word"))
        #expect(lyrics.lines == [.init(id: 0, start: 1.5, text: "Every word")])
    }

    @Test func onlyALongPauseIsAnInterlude() throws {
        let lyrics = try #require(Lyrics(lrc: "[00:12.00]One\n[00:15.00]\n[00:17.00]Two\n[00:20.00]\n[00:22.00]\n[00:40.00]Three\n[00:44.00]"))
        #expect(lyrics.lines.map(\.text) == ["", "One", "Two", "", "Three"])
        #expect(lyrics.lines.map(\.start) == [0, 12, 17, 20, 40])
        #expect(lyrics.end(of: 3) == 40)
        #expect(lyrics.end(of: 4) == nil)
    }

    @Test func theCurrentLineFollowsThePosition() throws {
        let lyrics = try #require(Lyrics(lrc: "[00:02.00]One\n[00:04.00]Two"))
        #expect([0, 2, 3.9, 4, 100].map { lyrics.index(at: $0) } == [nil, 0, 0, 1, 1])
    }

    @Test(arguments: ["", "Only words", "[00:01.00]", "[by:somebody]", "[00:99.00]Bad time", "[aa:bb]Bad time"])
    func withoutTimesThereAreNoLyrics(lrc: String) {
        #expect(Lyrics(lrc: lrc) == nil)
    }
}

struct LyricsMatchTests {
    private func record(_ title: String?, _ artist: String? = "Neon Harbor", _ duration: Double? = 200, _ text: String? = "[00:01.00]Found") -> LyricsMatch.Record {
        .init(trackName: title, artistName: artist, duration: duration, syncedLyrics: text)
    }

    private func finds(_ record: LyricsMatch.Record, title: String = "Slow Horizon", artist: String = "Neon Harbor") -> Bool {
        LyricsMatch.best(among: [record], title: title, artist: artist, duration: 201) != nil
    }

    @Test func sameSongUnderSlightlyOtherNames() {
        #expect(finds(record("slow horizon")))
        #expect(finds(record("11. Slow Horizon")))
        #expect(finds(record("Slow Horizon (feat. Mira Vale)", "Neon Harbor, Mira Vale")))
        #expect(finds(record("Slow Horizon"), title: "Slow Horizon - 2011 Remaster"))
        #expect(finds(record("ISIĞIN YOLU"), title: "Işığın Yolu"))
    }

    @Test func aDoubtfulAnswerIsNone() {
        #expect(!finds(record("Slow Horizons")))
        #expect(!finds(record("Slow Horizon", "Somebody Else")))
        #expect(!finds(record("Slow Horizon", "Neon Harbor", 260)))
        #expect(!finds(record("Slow Horizon", "Neon Harbor", nil)))
        #expect(!finds(record("Slow Horizon", "Neon Harbor", 200, nil)))
        #expect(!finds(record("Slow Horizon", "Neon Harbor", 200, "Words without times")))
        #expect(!finds(record(nil)))
        #expect(!finds(record("Slow Horizon (Acoustic)")))
    }

    @Test func theClosestRecordingWins() {
        let records = [record("Slow Horizon", "Neon Harbor", 203, "[00:01.00]Far"), record("Slow Horizon", "Neon Harbor", 201, "[00:01.00]Near")]
        #expect(LyricsMatch.best(among: records, title: "Slow Horizon", artist: "Neon Harbor", duration: 201)?.lines.first?.text == "Near")
    }

    @Test func onlyRemarksAreCutOff() {
        #expect(LyricsMatch.cleaned("Song (Part Two)") == "Song (Part Two)")
        #expect(LyricsMatch.cleaned("Song [Deluxe Version]") == "Song")
        #expect(LyricsMatch.cleaned("Left - Right") == "Left - Right")
        #expect(LyricsMatch.cleaned("(From the Sea)") == "(From the Sea)")
    }
}
