import SwiftUI

struct SoundSection: View {
    var model: IslandModel

    var body: some View {
        Section {
            Toggle("Show the volume when it changes", isOn: Bindable(model.preferences).showsVolume)
            Toggle("Hide the volume display of macOS", isOn: Binding { model.preferences.hidesSystemVolume } set: { isOn in
                model.preferences.hidesSystemVolume = isOn
                if isOn, !model.volumeKeys.isAllowed { model.volumeKeys.askForPermission() }
            })
            .disabled(!model.preferences.showsVolume)
            if model.preferences.showsVolume, model.preferences.hidesSystemVolume, !model.volumeKeys.isAllowed {
                LabeledContent {
                    Button("Allow…", action: model.volumeKeys.askForPermission)
                } label: {
                    SettingsNote(text: "Turn on Lately under Accessibility.", isWarning: true)
                }
            }
            Toggle("Play a sound when a timer is over", isOn: Binding { model.preferences.playsSound } set: { isOn in
                model.preferences.playsSound = isOn
                if isOn { model.playEndSound() }
            })
        } header: {
            Text("Sound")
        } footer: {
            Text("To hide it, Lately takes the volume keys itself. macOS shows its own display whenever the island cannot, such as over a full-screen app.")
                .foregroundStyle(.secondary)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.volumeKeys.update()
        }
    }
}
