import Testing
@testable import IslandCore

struct PlayerModesTests {
    @Test func onlyMusicRepeatsASingleSong() {
        #expect(PlayerModes.Repeat.choices(for: .music) == [.off, .all, .one])
        #expect(PlayerModes.Repeat.choices(for: .spotify) == [.off, .all])
    }

    @Test func theNextSongIsOnlyKnownInOrder() {
        #expect(PlayerModes(isShuffling: false, repeats: .off).keepsOrder)
        #expect(!PlayerModes(isShuffling: true, repeats: .off).keepsOrder)
        #expect(!PlayerModes(isShuffling: false, repeats: .one).keepsOrder)
        #expect(!PlayerModes().keepsOrder)
    }
}
