import SwiftUI

struct LevelSection: View {
    var model: IslandModel

    var body: some View {
        Section {
            Toggle("Show the volume when it changes", isOn: Bindable(model.preferences).showsVolume)
            Toggle("Show the brightness when it changes", isOn: Bindable(model.preferences).showsBrightness)
            Toggle("Hide the displays of macOS", isOn: Binding { model.preferences.hidesSystemLevels } set: { isOn in
                model.preferences.hidesSystemLevels = isOn
                if isOn, !model.levelKeys.isAllowed { model.levelKeys.askForPermission() }
            })
            .disabled(!showsAny)
            if showsAny, model.preferences.hidesSystemLevels, !model.levelKeys.isAllowed {
                LabeledContent {
                    Button("Allow…", action: model.levelKeys.askForPermission)
                } label: {
                    SettingsNote(text: "Turn on Holm under Accessibility.", isWarning: true)
                }
            }
        } header: {
            Text("Volume and brightness")
        } footer: {
            Text("To hide them, Holm takes these keys itself. macOS shows its own display whenever the island cannot, such as over a full-screen app.")
                .foregroundStyle(.secondary)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.levelKeys.update()
        }
        Section("Sound") {
            Toggle("Play a sound when a timer is over", isOn: Binding { model.preferences.playsSound } set: { isOn in
                model.preferences.playsSound = isOn
                if isOn { model.playEndSound() }
            })
        }
    }

    private var showsAny: Bool { model.preferences.showsVolume || model.preferences.showsBrightness }
}
