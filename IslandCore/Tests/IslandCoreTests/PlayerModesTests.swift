import Testing
@testable import IslandCore

struct PlayerModesTests {
    @Test func onlyMusicRepeatsASingleSong() {
        #expect(PlayerModes.Repeat.choices(for: .music) == [.off, .all, .one])
        #expect(PlayerModes.Repeat.choices(for: .spotify) == [.off, .all])
    }
}
