import Foundation
import Testing
@testable import IslandCore

struct ShelfTests {
    private func file(_ name: String) -> URL { URL(filePath: "/tmp/\(name)") }

    @Test func keepsOrderAndSkipsDuplicates() {
        var shelf = ShelfList()
        shelf.add([.file(file("a")), .file(file("b")), .file(file("a"))])
        shelf.add(ShelfItem.items(files: [URL(filePath: "/tmp/x/../b")], links: [], linkTitle: nil, text: nil))
        #expect(shelf.files == [file("a"), file("b")])
    }

    @Test func holdsTwentyFiles() {
        var shelf = ShelfList()
        #expect(shelf.add((0..<25).map { .file(file("\($0)")) }) == 5)
        #expect(shelf.files.count == 20)
        #expect(shelf.add([.file(file("0"))]) == 0)
        shelf.remove(.file(file("0")))
        #expect(!shelf.isFull)
    }

    @Test func removingLeavesTheFileAlone() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try Data("content".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        var shelf = ShelfList()
        shelf.add([.file(url)])
        shelf.remove(.file(url))
        #expect(shelf.files.isEmpty)
        #expect(FileManager.default.fileExists(atPath: url.path()))
    }

    @Test func onlyAFreshFileDragCounts() {
        var watcher = DragWatcher()
        #expect(!watcher.isDragging(changeCount: 7, hasContent: true))
        watcher.mousePressed(changeCount: 7)
        #expect(!watcher.isDragging(changeCount: 7, hasContent: true))
        #expect(!watcher.isDragging(changeCount: 8, hasContent: false))
        #expect(watcher.isDragging(changeCount: 8, hasContent: true))
        watcher.mouseReleased(changeCount: 8)
        #expect(!watcher.isDragging(changeCount: 8, hasContent: true))
    }

    @Test func screenshotsNeverPushOutWhatTheUserPutThere() {
        var list = ShelfList()
        list.add((0..<18).map { .file(URL(filePath: "/own/\($0)")) })
        for number in 0..<5 { _ = list.addScreenshot(URL(filePath: "/shot/\(number)")) }
        #expect(list.files.count == ShelfList.limit)
        #expect(list.screenshots == [3, 4].map { URL(filePath: "/shot/\($0)") })
        #expect(list.add(["a", "b", "c"].map { .file(URL(filePath: "/own/\($0)")) }) == 1)
        #expect(list.screenshots.isEmpty)
        #expect(list.addScreenshot(URL(filePath: "/shot/9")) == false)
    }

    @Test func onlyTheLastScreenshotsStay() {
        var list = ShelfList()
        for number in 0..<12 { _ = list.addScreenshot(URL(filePath: "/shot/\(number)")) }
        #expect(list.files.count == ShelfList.screenshotLimit)
        #expect(list.files.last == URL(filePath: "/shot/11"))
    }

    @Test func aFolderReportsEveryNewFileOnce() {
        var watch = FolderWatch(names: ["old.png"])
        #expect(watch.added(in: ["old.png", ".new.png"]).isEmpty)
        #expect(watch.added(in: ["old.png", "new.png"]) == ["new.png"])
        #expect(watch.added(in: ["old.png", "new.png"]).isEmpty)
        #expect(watch.added(in: ["new.png"]).isEmpty)
    }

    private let page = URL(string: "https://www.example.com/a/page")!

    @Test func aDragBringsWhatSaysTheMost() {
        #expect(ShelfItem.items(files: [file("a")], links: [page], linkTitle: "Page", text: "x") == [.file(file("a"))])
        #expect(ShelfItem.items(files: [], links: [page], linkTitle: " Page ", text: "x") == [.link(page, title: "Page")])
        #expect(ShelfItem.items(files: [], links: [], linkTitle: nil, text: " https://www.example.com/a/page\n") == [.link(page, title: nil)])
        #expect(ShelfItem.items(files: [], links: [URL(string: "mailto:a@example.com")!], linkTitle: nil, text: "two words") == [.text("two words")])
        #expect(ShelfItem.items(files: [], links: [], linkTitle: nil, text: " \n ").isEmpty)
        #expect(ShelfItem.items(files: [], links: [], linkTitle: nil, text: String(repeating: "a", count: ShelfItem.longestText + 1)).isEmpty)
    }

    @Test func linksAndTextsHaveNames() {
        #expect(ShelfItem.link(page, title: nil).title == "example.com")
        #expect(ShelfItem.link(page, title: nil).detail == "/a/page")
        #expect(ShelfItem.link(page, title: "Page").detail == "example.com")
        #expect(ShelfItem.text("\n  First line  \nSecond").title == "First line")
    }

    @Test func everythingSharesTheSameRoom() {
        var shelf = ShelfList()
        shelf.add([.link(page, title: nil), .link(page, title: "Page"), .text("a"), .text("a"), .file(file("a"))])
        #expect(shelf.items == [.link(page, title: nil), .text("a"), .file(file("a"))])
        #expect(shelf.files == [file("a")])
        #expect(shelf.add((0..<18).map { .text("\($0)") }) == 1)
        shelf.remove(.text("a"))
        #expect(!shelf.isFull)
    }

    @Test func linksAndTextsBecomeOneText() throws {
        let page = try #require(URL(string: "https://example.com/a"))
        #expect(ShelfItem.text(of: [.text("first\n"), .file(file("a")), .link(page, title: "A page"), .text("last")]) == "first\nhttps://example.com/a\nlast")
        #expect(ShelfItem.text(of: [.file(file("a"))]) == nil)
        #expect(ShelfItem.text(of: []) == nil)
    }
}
