import SwiftUI

struct LyricsSection: View {
    var model: IslandModel

    var body: some View {
        Section {
            Toggle("Show lyrics", isOn: Binding { model.preferences.showsLyrics } set: { model.showLyrics($0) })
        } header: {
            Text("Music")
        } footer: {
            Text("Works with Spotify and Music. To find the words, Holm sends the title and the artist to lrclib.net while the island shows the song.")
                .foregroundStyle(.secondary)
        }
    }
}
