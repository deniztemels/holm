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
}
