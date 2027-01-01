import Foundation
import Testing
@testable import IslandCore

struct ClipboardTests {
    private func text(_ text: String, size: Int = 0) -> ClipboardItem {
        ClipboardItem(content: .text(text), parts: [["a": Data(count: size)]])
    }

    @Test func secretsAreNeverRead() {
        #expect(ClipboardFormat.isSecret(["public.utf8-plain-text", "org.nspasteboard.ConcealedType"]))
        #expect(!ClipboardFormat.isSecret(["public.utf8-plain-text"]))
    }

    @Test func readsOnlyWhatIsNeededToCopyAgain() {
        #expect(ClipboardFormat.wanted(from: ["public.html", "com.app.private", "public.utf8-plain-text"]) == ["public.utf8-plain-text", "public.html"])
        #expect(ClipboardFormat.wanted(from: ["public.tiff", "public.png"]) == ["public.png"])
        #expect(ClipboardFormat.wanted(from: ["public.file-url", "public.tiff"]) == ["public.file-url"])
        #expect(ClipboardFormat.wanted(from: ["com.app.private"]).isEmpty)
    }

    @Test func tellsLinksFromTextAndIgnoresBlanks() {
        let key = ClipboardFormat.text
        #expect(ClipboardFormat.content(of: [[key: Data("https://apple.com ".utf8)]]) == .link("https://apple.com"))
        #expect(ClipboardFormat.content(of: [[key: Data("see https://apple.com".utf8)]]) == .text("see https://apple.com"))
        #expect(ClipboardFormat.content(of: [[key: Data(" \n".utf8)]]) == nil)
        #expect(ClipboardFormat.content(of: [["public.png": Data([1])]]) == .image)
        let files = ["file:///a.txt", "file:///b.txt"].map { [ClipboardFormat.file: Data($0.utf8)] }
        #expect(ClipboardFormat.content(of: files) == .files([URL(string: "file:///a.txt")!, URL(string: "file:///b.txt")!]))
    }

    @Test func readsTheColorOfACode() {
        let green = CalendarEvent.RGB(red: 29.0 / 255, green: 185.0 / 255, blue: 84.0 / 255)
        let white = CalendarEvent.RGB(red: 1, green: 1, blue: 1)
        #expect(text("#1DB954").color == green)
        #expect(text(" #fff\n").color == white)
        for other in ["1DB954", "#12", "#12345", "#ship", "see #1DB954", "#", ""] { #expect(text(other).color == nil) }
        #expect(ClipboardItem(content: .link("#1DB954"), parts: []).color == nil)
    }

    @Test func pinsOfAnOlderVersionStayReadable() throws {
        let item = ClipboardItem(content: .text("a"), parts: [["a": Data([1])]], source: "Notes")
        let old = try JSONEncoder().encode(item)
        #expect(!String(decoding: old, as: UTF8.self).contains("app"))
        #expect(try JSONDecoder().decode(ClipboardItem.self, from: old) == item)
    }

    @Test func theSameCopyMovesUpInsteadOfTurningUpTwice() {
        var history = ClipboardHistory()
        history.add(text("a"))
        history.add(text("b"))
        let first = history.items[1].id
        history.add(text("a"))
        #expect(history.items.map(\.content) == [.text("a"), .text("b")])
        #expect(history.items[0].id == first)
    }

    @Test func oldAndLargeCopiesMakeRoom() {
        var history = ClipboardHistory()
        for number in 0..<30 { history.add(text("\(number)")) }
        #expect(history.items.count == ClipboardHistory.limit)
        #expect(history.items[0].content == .text("29"))
        history.add(text("huge", size: ClipboardHistory.itemSize + 1))
        #expect(history.items[0].content == .text("29"))
        for number in 0..<8 { history.add(text("large \(number)", size: ClipboardHistory.itemSize)) }
        #expect(history.items.reduce(0) { $0 + $1.size } <= ClipboardHistory.totalSize)
        #expect(history.items[0].content == .text("large 7"))
    }

    @Test func aPinnedCopyStaysOnTopAndOutsideOfTheLimit() {
        var history = ClipboardHistory()
        history.add(text("keep"))
        let id = history.items[0].id
        #expect(history.togglePin(id) == true)
        for number in 0..<30 { history.add(text("\(number)")) }
        history.add(text("keep"))
        #expect(history.items.count == ClipboardHistory.limit)
        #expect(history.all.first?.id == id)
        #expect(history.all.filter { $0.content == .text("keep") }.count == 1)
        history.removeAll()
        #expect(history.all.map(\.id) == [id])
        history.togglePin(id)
        #expect(history.pinned.isEmpty && history.items.map(\.id) == [id])
    }

    @Test func pinsHaveALimitToo() {
        var history = ClipboardHistory()
        var answers: [Bool] = []
        for number in 0...ClipboardHistory.limit {
            history.add(text("\(number)"))
            answers.append(history.togglePin(history.items[0].id))
        }
        #expect(answers.filter { $0 }.count == ClipboardHistory.limit)
        #expect(history.items.count == 1)
    }

    @Test func searchForgivesSpelling() {
        var history = ClipboardHistory()
        history.add(ClipboardItem(content: .text("Işık ve Gölge"), parts: [["a": Data([1])]], source: "Notes"))
        history.add(ClipboardItem(content: .files([URL(filePath: "/tmp/Report Final.pdf")]), parts: [["a": Data([2])]], source: "Finder"))
        #expect(history.matching("isik GOLGE").count == 1)
        #expect(history.matching("notes gölge").count == 1)
        #expect(history.matching("final").count == 1)
        #expect(history.matching("tmp").isEmpty)
        #expect(history.matching("  ").count == 2)
    }

    @Test func aPinSurvivesItsFile() throws {
        let item = ClipboardItem(content: .link("https://apple.com"), parts: [["a": Data([1, 2])]], source: "Safari")
        #expect(try PropertyListDecoder().decode(ClipboardItem.self, from: PropertyListEncoder().encode(item)) == item)
    }

    @Test func looksOnlyAtTheBeginningForItsLine() {
        func line(_ content: ClipboardItem.Content) -> String { ClipboardItem(content: content, parts: []).line }
        #expect(line(.text("\n  One\n\ttwo  \n")) == "One two")
        #expect(line(.text("  " + String(repeating: "a", count: 500))).count == 120)
        #expect(line(.text(String(repeating: "a", count: 119) + " b")).count == 119)
        #expect(line(.link("https://www.example.com/a")) == "example.com/a")
        #expect(line(.files([URL(filePath: "/tmp/a.pdf"), URL(filePath: "/tmp/b.pdf")])) == "2 files")
        #expect(line(.image) == "Image")
    }

    @Test func searchesWithKeysThatWereMadeBefore() {
        var history = ClipboardHistory()
        history.add(ClipboardItem(content: .text("Gölge"), parts: [], source: "Notes"))
        history.add(ClipboardItem(content: .text("Işık"), parts: [], source: "Notes"))
        let keys = Dictionary(uniqueKeysWithValues: history.all.map { ($0.id, $0.searchKey) })
        var asked = 0
        let found = history.matching("golge notes") { item in
            asked += 1
            return keys[item.id]!
        }
        #expect(found.map(\.line) == ["Gölge"])
        // Once for each copy, however many words there are.
        #expect(asked == 2)
        #expect(history.matching(" ") { _ in Issue.record("Nothing to look for"); return "" }.count == 2)
    }

    @Test func searchesFarIntoALongText() {
        func item(_ length: Int) -> ClipboardItem { ClipboardItem(content: .text(String(repeating: "a", count: length) + " needle"), parts: []) }
        #expect(item(150_000).searchKey.contains("needle"))
        #expect(!item(300_000).searchKey.contains("needle"))
    }
}
