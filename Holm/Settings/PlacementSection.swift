import SwiftUI

/// Where the island stands and when it may cover a full-screen app.
struct PlacementSection: View {
    var preferences: Preferences
    @State private var screens = Self.connected

    private struct Screen: Identifiable, Equatable {
        var id: String
        var name: String
    }

    private static var connected: [Screen] {
        NSScreen.screens.compactMap { screen in screen.stableID.map { Screen(id: $0, name: screen.localizedName) } }
    }

    var body: some View {
        Section {
            Picker("Show the island on", selection: Bindable(preferences).screen) {
                Text("Screen with the menu bar").tag(String?.none)
                ForEach(screens) { Text($0.name).tag(String?.some($0.id)) }
                if let chosen = preferences.screen, !screens.contains(where: { $0.id == chosen }) {
                    Text("A screen that is not connected").tag(String?.some(chosen))
                }
            }
            Picker("In full-screen apps", selection: Bindable(preferences).fullScreen) {
                ForEach(Preferences.FullScreen.allCases, id: \.self) { Text($0.title).tag($0) }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)) { _ in
            screens = Self.connected
        }
    }
}

private extension Preferences.FullScreen {
    var title: String {
        switch self {
        case .never: "Stay away"
        case .important: "Only for what needs you"
        case .always: "Always show"
        }
    }
}
