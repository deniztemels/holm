import SwiftUI

/// A plain window, because an app without a Dock icon cannot rely on the Settings scene to come to the front.
final class SettingsWindow {
    private let model: IslandModel
    private(set) var window: NSWindow?

    init(model: IslandModel) {
        self.model = model
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        // macOS may refuse the activation while another app is in front. The window still has to be seen.
        window.orderFrontRegardless()
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
        window.title = "Lately Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
