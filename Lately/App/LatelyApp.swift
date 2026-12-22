import SwiftUI

@main
struct LatelyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // Never shown. A scene is required, and it brings the main menu with its shortcuts.
        Settings { EmptyView() }
            .commands {
                CommandGroup(replacing: .appSettings) {
                    Button("Settings…") { appDelegate.openSettings() }
                        // Otherwise a Turkish keyboard turns the comma into another letter.
                        .keyboardShortcut(",", modifiers: .command, localization: .custom)
                }
                CommandGroup(replacing: .saveItem) {
                    Button("Close") { NSApp.keyWindow?.performClose(nil) }
                        .keyboardShortcut("w")
                }
            }
    }
}
