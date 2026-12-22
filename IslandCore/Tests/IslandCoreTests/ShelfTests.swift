import Foundation
import Testing
@testable import IslandCore

struct ShelfTests {
    private func file(_ name: String) -> URL { URL(filePath: "/tmp/\(name)") }

    @Test func keepsOrderAndSkipsDuplicates() {
        var shelf = ShelfList()
        shelf.add([file("a"), file("b"), file("a"), URL(string: "https://example.com")!])
        shelf.add([URL(filePath: "/tmp/x/../b")])
        #expect(shelf.files == [file("a"), file("b")])
    }

    @Test func holdsTwentyFiles() {
        var shelf = ShelfList()
        #expect(shelf.add((0..<25).map { file("\($0)") }) == 5)
        #expect(shelf.files.count == 20)
        #expect(shelf.add([file("0")]) == 0)
        shelf.remove(file("0"))
        #expect(!shelf.isFull)
    }

    @Test func removingLeavesTheFileAlone() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try Data("content".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        var shelf = ShelfList()
        shelf.add([url])
        shelf.remove(url)
        #expect(shelf.files.isEmpty)
        #expect(FileManager.default.fileExists(atPath: url.path()))
    }

    @Test func onlyAFreshFileDragCounts() {
        var watcher = DragWatcher()
        #expect(!watcher.isDraggingFiles(changeCount: 7, hasFiles: true))
        watcher.mousePressed(changeCount: 7)
        #expect(!watcher.isDraggingFiles(changeCount: 7, hasFiles: true))
        #expect(!watcher.isDraggingFiles(changeCount: 8, hasFiles: false))
        #expect(watcher.isDraggingFiles(changeCount: 8, hasFiles: true))
        watcher.mouseReleased(changeCount: 8)
        #expect(!watcher.isDraggingFiles(changeCount: 8, hasFiles: true))
    }
}
