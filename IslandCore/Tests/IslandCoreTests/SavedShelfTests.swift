import Foundation
import Testing
@testable import IslandCore

struct SavedShelfTests {
    private let letter = URL(filePath: "/tmp/letter.pdf"), photo = URL(filePath: "/tmp/photo.png"), shot = URL(filePath: "/tmp/shot.png")

    private func shelf(_ items: [ShelfItem], shots: [URL] = []) -> ShelfList {
        var list = ShelfList()
        list.add(items)
        shots.forEach { _ = list.addScreenshot($0) }
        return list
    }

    @Test func survivesARelaunch() throws {
        let list = shelf([.file(letter), .link(URL(string: "https://example.com/a")!, title: "A"), .text("two\nlines")], shots: [shot])
        #expect(try PropertyListDecoder().decode(ShelfList.self, from: PropertyListEncoder().encode(list)) == list)
    }

    @Test func followsAFileThatMoved() {
        let place = URL(filePath: "/tmp/letters/letter.pdf")
        let list = shelf([.file(letter), .file(photo)], shots: [shot]).moved([letter: place, shot: photo])
        #expect(list.files == [place, photo])
        // It became a file that somebody put there by hand, or at least it is there only once.
        #expect(list.screenshots == [photo])
    }

    @Test func whatCameInTheMeantimeStays() {
        var list = shelf([.text("new"), .file(letter)], shots: [shot])
        list.restore(shelf([.file(letter), .file(photo)]))
        #expect(list.items == [.file(letter), .file(photo), .text("new"), .file(shot)])
        #expect(list.screenshots == [shot])
    }

    @Test func aFullShelfTakesNothingMore() {
        var list = shelf([.text("new")])
        list.restore(shelf((0..<ShelfList.limit).map { .text("\($0)") }))
        #expect(list.items.count == ShelfList.limit && !list.items.contains(.text("new")))
    }
}
