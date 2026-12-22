import IslandCore
import SwiftUI

/// Shows what macOS allows. Only the Allow button asks for anything.
struct PermissionSection: View {
    var calendar: CalendarStore
    @State private var players: [MusicPlayer: PlayerRemote.Permission] = [:]

    var body: some View {
        Section("Permissions") {
            LabeledContent("Calendar") {
                switch calendar.access {
                case .allowed: Text("Allowed")
                case .notAsked: Button("Allow…", action: calendar.requestAccess)
                case .denied: settingsButton("Privacy_Calendars")
                }
            }
            ForEach(MusicPlayer.allCases, id: \.self) { player in
                LabeledContent("Control \(player.name)") {
                    switch players[player] {
                    case .allowed: Text("Allowed")
                    case .denied: settingsButton("Privacy_Automation")
                    case .notAsked: Text("Asked at the first button press")
                    case .notRunning, nil: Text("Known once \(player.name) is open")
                    }
                }
            }
        }
        .task { await refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            calendar.updateAccess()
            Task { await refresh() }
        }
    }

    private func refresh() async {
        for player in MusicPlayer.allCases { players[player] = await PlayerRemote.permission(for: player) }
    }

    private func settingsButton(_ pane: String) -> some View {
        HStack {
            Text("Not allowed")
            Button("Open System Settings…") {
                guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") else { return }
                NSWorkspace.shared.open(url)
            }
        }
    }
}

private extension MusicPlayer {
    var name: String {
        switch self {
        case .spotify: "Spotify"
        case .music: "Music"
        }
    }
}
