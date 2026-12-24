import Testing
@testable import IslandCore

struct NewFileNameTests {
    @Test func countsLikeTheFinder() {
        #expect(Array(NewFileName.candidates("photo small", "jpg").prefix(3)) == ["photo small.jpg", "photo small 2.jpg", "photo small 3.jpg"])
    }

    @Test func comparesSizes() {
        #expect(NewFileName.comparison(new: 1_200_000, old: 4_800_000) == "1.2 MB, was 4.8 MB")
    }
}
