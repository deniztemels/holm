import Foundation
import Testing
@testable import IslandCore

struct DownloadTests {
    private let now = Date(timeIntervalSinceReferenceDate: 0)

    /// Plays a folder over time and returns what was announced.
    private func finished(from start: [String] = ["old.zip"], _ steps: [(second: Double, names: [String])]) -> [String] {
        var watch = DownloadWatch(names: start, at: now)
        return steps.flatMap { watch.finished(in: $0.names, at: now + $0.second) }
    }

    @Test func chromeRenamesTwice() {
        #expect(finished([
            (1, ["old.zip", ".com.google.Chrome.x"]), (2, ["old.zip", "Unconfirmed 1.crdownload"]), (3, ["old.zip", "film.mov.crdownload"]),
            (20, ["old.zip", "film.mov"]), (21, ["old.zip", "film.mov"])
        ]) == ["film.mov"])
    }

    @Test func firefoxPutsAnEmptyFileThereFirst() {
        #expect(finished([(1, ["old.zip", "film.mov"]), (1.2, ["old.zip", "film.mov", "aBc1.mov.part"]), (20, ["old.zip", "film.mov"])]) == ["film.mov"])
    }

    @Test func safariUnpacksAndTakesAMoment() {
        #expect(finished([(1, ["old.zip", "app.zip.download"]), (20, ["old.zip"]), (21, ["old.zip", "App"])]) == ["App"])
        // The file may also be there before the unfinished one is gone.
        #expect(finished([(1, ["a.pdf.download"]), (20, ["a.pdf.download", "a.pdf"]), (20.1, ["a.pdf"])]) == ["a.pdf"])
    }

    @Test func shortAndCancelledDownloadsSayNothing() {
        #expect(finished([(1, ["old.zip", "a.png.crdownload"]), (2, ["old.zip", "a.png"])]).isEmpty)
        #expect(finished([(1, ["old.zip", "a.zip.crdownload"]), (20, ["old.zip"]), (24, ["old.zip"]), (25, ["old.zip", "note.txt"])]).isEmpty)
        #expect(finished([(5, ["old.zip", "saved by hand.txt"])]).isEmpty)
    }

    @Test func numbersAreNoTitle() {
        #expect(DownloadWatch.title(of: "Unconfirmed 164409.crdownload") == nil)
        #expect(DownloadWatch.title(of: "Report 2024.pdf.crdownload") == "Report 2024.pdf")
        #expect(DownloadWatch.title(of: "film.mov") == "film.mov")
    }

    @Test func severalAtOnce() {
        #expect(finished([
            (1, ["a.zip.crdownload"]), (2, ["a.zip.crdownload", "b.zip.crdownload"]), (20, ["a.zip", "b.zip.crdownload"]), (30, ["a.zip", "b.zip"])
        ]) == ["a.zip", "b.zip"])
        // Both end between two looks.
        #expect(finished([(1, ["a.zip.crdownload"]), (2, ["a.zip.crdownload", "b.zip.crdownload"]), (20, ["a.zip", "b.zip"])]) == ["a.zip", "b.zip"])
    }

    @Test func aDownloadFromBeforeTheStartStillEnds() {
        #expect(finished(from: ["a.zip.crdownload", "given up.zip.crdownload"], [(20, ["a.zip", "given up.zip.crdownload"])]) == ["a.zip"])
    }

    @Test func progressIsOneLineForAll() {
        func download(_ name: String, _ done: Int64, _ total: Int64, from second: Double = 0) -> DownloadProgress {
            DownloadProgress(name: name, start: now + second, done: done, total: total)
        }
        let one = DownloadProgress.activity(for: [download("film.mov", 420_000_000, 1_000_000_000)], at: now + 5)
        #expect(one?.title == "film.mov")
        #expect(one?.badge == "42%")
        #expect(one?.detail == "420 MB of 1 GB")
        let two = DownloadProgress.activity(for: [download("a", 100, 200), download("b", 0, 200)], at: now + 5)
        #expect(two?.title == "2 downloads")
        #expect(two?.badge == "25%")
        #expect(DownloadProgress.activity(for: [download("a", 100, 200, from: 4)], at: now + 5) == nil)
        #expect(DownloadProgress.activity(for: [download("a", 100, -1)], at: now + 5) == nil)
        #expect(DownloadProgress.activity(for: [], at: now) == nil)
    }
}
