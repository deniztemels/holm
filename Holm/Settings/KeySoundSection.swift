import IslandCore
import SwiftUI

struct KeySoundSection: View {
    var store: KeySoundStore

    var body: some View {
        let settings = Bindable(store).settings
        Section {
            Toggle("Play a sound for every key", isOn: Binding { store.settings.isOn } set: { store.turn($0) })
            if store.settings.isOn {
                if !store.isAllowed {
                    LabeledContent {
                        Button("Allow…", action: store.askForPermission)
                    } label: {
                        SettingsNote(text: "Turn on Holm under Input Monitoring. macOS may want to open Holm again.", isWarning: true)
                    }
                }
                Picker("Keyboard", selection: settings.voice) {
                    ForEach(KeyVoice.allCases, id: \.self) { Text("\($0.name), \($0.character)").tag($0) }
                }
                LabeledContent("Volume") {
                    HStack {
                        Slider(value: settings.volume, in: 0.05...1) { Text("Volume") } minimumValueLabel: {
                            Image(systemName: "speaker.fill").accessibilityHidden(true)
                        } maximumValueLabel: {
                            Image(systemName: "speaker.wave.3.fill").accessibilityHidden(true)
                        }
                        .labelsHidden()
                        .frame(width: 190)
                        Button("Listen", action: store.demonstrate)
                    }
                }
                Toggle("Ring a bell for Return", isOn: settings.ringsOnReturn)
                Toggle("Click with the mouse as well", isOn: settings.clicksWithMouse)
                Toggle("Stay quiet while the microphone is in use", isOn: settings.restsInCalls)
            }
        } header: {
            Text("Keyboard sounds")
        } footer: {
            Text("Holm only learns that a key moved and where it sits, to let it sound from there. Nothing is stored or sent, and macOS shows it nothing while you type a password.")
                .foregroundStyle(.secondary)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in store.updateAccess() }
    }
}
