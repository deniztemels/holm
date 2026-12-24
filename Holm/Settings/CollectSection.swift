import SwiftUI

struct CollectSection: View {
    var model: IslandModel

    var body: some View {
        Section {
            Toggle("Keep what I copy", isOn: Binding { model.clipboard.state != .off } set: { model.keepClipboard($0) })
            if model.clipboard.state == .blocked {
                SettingsNote(text: "macOS would ask for every copy. Allow Holm under Paste from Other Apps, then turn this off and on.", isWarning: true)
            }
            Toggle("Put new screenshots on the shelf", isOn: Binding { model.preferences.collectsScreenshots } set: { model.collectScreenshots($0) })
            if model.screenshots.state == .blocked {
                SettingsNote(text: "Allow the folder under Files and Folders, then turn this off and on.", isWarning: true)
            }
        } header: {
            Text("Clipboard and screenshots")
        } footer: {
            Text("The last 20 copies stay in memory until Holm quits. Only what you pin is kept on this Mac. What password managers mark as secret is never read.")
                .foregroundStyle(.secondary)
        }
    }
}
