import Foundation
import Testing
@testable import IslandCore

struct DiskTests {
    private func disk(_ name: String) -> Disk { Disk(url: URL(filePath: "/Volumes/\(name)"), name: name, free: 32_000_000_000) }

    @Test func onlyADiskThatWasNotThereIsNews() {
        var watch = DiskWatch()
        #expect(watch.news(in: [disk("A")]) == nil)
        #expect(watch.news(in: [disk("A"), disk("B")])?.name == "B")
        #expect(watch.news(in: [disk("A"), disk("B")]) == nil)
        #expect(watch.news(in: [disk("A")]) == nil)
        #expect(watch.news(in: [disk("A"), disk("B")])?.name == "B")
    }

    @Test func theDiskOfTheMacAndANetworkAreLeftOut() {
        #expect(!Disk.isRemovable(isLocal: true, isInternal: true, isEjectable: false, isRemovable: false))
        #expect(!Disk.isRemovable(isLocal: false, isInternal: false, isEjectable: true, isRemovable: false))
        #expect(Disk.isRemovable(isLocal: true, isInternal: false, isEjectable: false, isRemovable: false))
        // A card in the slot of a MacBook Pro.
        #expect(Disk.isRemovable(isLocal: true, isInternal: true, isEjectable: true, isRemovable: true))
    }

    @Test func saysHowMuchIsFreeAndHowItEnded() {
        #expect(disk("A").connected.detail == "32 GB free")
        #expect(disk("A").connected.action == .eject(URL(filePath: "/Volumes/A")))
        #expect(disk("A").ejected(true).detail == "Safe to remove")
        #expect(disk("A").ejected(false).detail == "Still in use")
    }
}
