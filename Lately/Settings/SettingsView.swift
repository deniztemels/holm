import IslandCore
import SwiftUI

struct SettingsView: View {
    var model: IslandModel
    @State private var loginItem = LoginItem()

    var body: some View {
        Form {
            Section {
                Toggle("Open Lately at login", isOn: Binding { loginItem.isOn } set: { loginItem.set($0) })
                if let note = loginItem.note { SettingsNote(text: note) }
                LabeledContent("Introduction") { Button("Show Again") { model.open(.welcome) } }
            }
            Section {
                LabeledContent("Open the island") { ShortcutRecorder(store: model.shortcut) }
                if let problem = model.shortcut.problem { SettingsNote(text: problem.text, isWarning: true) }
                Picker("When the pointer rests on it", selection: Bindable(model.preferences).hoverAction) {
                    ForEach(HoverMachine.Action.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Toggle("Swipe on it to change track and volume", isOn: Bindable(model.preferences).usesGestures)
            } footer: {
                Text("If another app uses the same shortcut, both may react to it.")
                    .foregroundStyle(.secondary)
            }
            Section {
                ForEach(ActivityGroup.allCases, id: \.self) { group in
                    Toggle(isOn: Binding { model.preferences.shows(group) } set: { model.preferences.setShows($0, group) }) {
                        Label(group.title, systemImage: group.symbol)
                    }
                }
            } header: {
                Text("Show in the island")
            } footer: {
                Text("Claude Code needs the hook from the Integrations folder.")
                    .foregroundStyle(.secondary)
            }
            PlacementSection(preferences: model.preferences)
            Section {
                Toggle("Play a sound when a timer is over", isOn: Binding { model.preferences.playsSound } set: { isOn in
                    model.preferences.playsSound = isOn
                    if isOn { model.playEndSound() }
                })
            }
            PermissionSection(calendar: model.calendar)
        }
        .formStyle(.grouped)
        // Scrolls, because all of it is taller than a small screen.
        .frame(width: 460, height: 700)
        .onAppear { loginItem.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginItem.refresh()
        }
    }
}

struct SettingsNote: View {
    var text: String
    var isWarning = false

    var body: some View {
        Label(text, systemImage: isWarning ? "exclamationmark.triangle.fill" : "info.circle")
            .font(.callout)
            .foregroundStyle(isWarning ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
    }
}

private extension ShortcutStore.Problem {
    var text: String {
        switch self {
        case .usedByMacOS: "macOS already uses this shortcut. Choose another one."
        case .usedByAnotherApp: "Another app already uses this shortcut. Choose another one."
        case .refused: "macOS did not accept this shortcut. Choose another one."
        }
    }
}

private extension HoverMachine.Action {
    var title: String {
        switch self {
        case .peek: "Show a quick look"
        case .open: "Open the panel"
        case .nothing: "Do nothing"
        }
    }
}

private extension ActivityGroup {
    var title: String {
        switch self {
        case .agents: "Claude Code"
        case .timer: "Timer"
        case .calendar: "Next event"
        case .system: "Battery and system warnings"
        case .music: "Music"
        case .devices: "Charger, headphones and microphone"
        }
    }

    var symbol: String {
        switch self {
        case .agents: "terminal"
        case .timer: "timer"
        case .calendar: "calendar"
        case .system: "gauge.with.dots.needle.67percent"
        case .music: "music.note"
        case .devices: "bolt.fill"
        }
    }
}
