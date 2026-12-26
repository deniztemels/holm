import SwiftUI

struct LyricsSection: View {
    var model: IslandModel

    var body: some View {
        Section {
            Toggle("Show lyrics", isOn: Binding { model.preferences.showsLyrics } set: { model.showLyrics($0) })
            Toggle("Move the waves with the sound", isOn: Binding { model.preferences.followsSound } set: { model.followSound($0) })
            if model.preferences.followsSound, SoundLevels.shared.hearsNothing {
                SettingsNote(text: "Holm hears nothing. Allow it in System Settings under Privacy & Security, Screen & System Audio Recording.", isWarning: true)
            }
        } header: {
            Text("Music")
        } footer: {
            Text("Works with Spotify and Music. To find the words, Holm sends the title and the artist to lrclib.net while the island shows the song.\n\nFor the waves, macOS asks whether Holm may listen to what the Mac plays. The sound becomes five numbers and is never kept.")
                .foregroundStyle(.secondary)
        }
    }
}
