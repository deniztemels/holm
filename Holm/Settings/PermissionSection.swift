import IslandCore
import SwiftUI

/// Shows what macOS allows. Only the Allow button asks for anything.
struct PermissionSection: View {
    var calendar: CalendarStore
    var reminders: ReminderStore
    @State private var players: [MusicPlayer: PlayerRemote.Permission] = [:]

    var body: some View {
        Section("Permissions") {
            LabeledContent("Calendar") {
                switch calendar.access {
                case .allowed: Text("Allowed")
                case .notAsked: Button("Allow…", action: calendar.requestAccess)
                case .denied: settingsButton(.calendars)
                }
            }
            LabeledContent("Reminders") {
                switch reminders.access {
                case .allowed: Text("Allowed")
                case .notAsked: Button("Allow…", action: reminders.requestAccess)
                case .denied: settingsButton(.reminders)
                }
            }
            ForEach(MusicPlayer.allCases, id: \.self) { player in
                LabeledContent("Control \(player.name)") {
                    switch players[player] {
                    case .allowed: Text("Allowed")
                    case .denied: settingsButton(.automation)
                    case .notAsked: Text("Asked at the first button press")
                    case .notRunning, nil: Text("Known once \(player.name) is open")
                    }
                }
            }
        }
        .task { await refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            calendar.updateAccess()
            reminders.updateAccess()
            Task { await refresh() }
        }
    }

    private func refresh() async {
        for player in MusicPlayer.allCases { players[player] = await PlayerRemote.permission(for: player) }
    }

    private func settingsButton(_ pane: SystemSettings.Pane) -> some View {
        HStack {
            Text("Not allowed")
            Button("Open System Settings…") { SystemSettings.open(pane) }
        }
    }
}

extension MusicPlayer {
    var name: String {
        switch self {
        case .spotify: "Spotify"
        case .music: "Music"
        }
    }
}
