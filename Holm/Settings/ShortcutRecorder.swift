import IslandCore
import SwiftUI

/// Shows the shortcut. Click it and type a new one. Escape keeps the old one.
struct ShortcutRecorder: View {
    var store: ShortcutStore
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 6) {
            Button(title) { monitor == nil ? record() : stop() }
                .accessibilityLabel("Shortcut")
                .accessibilityValue(title)
            if store.shortcut != nil, monitor == nil {
                Button("Remove shortcut", systemImage: "xmark.circle.fill") { store.set(nil) }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .help("Remove shortcut")
            }
        }
        .onDisappear(perform: stop)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }
    }

    private var title: String {
        monitor != nil ? "Type a shortcut" : store.shortcut?.title ?? "Record Shortcut"
    }

    private func record() {
        store.pause()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let shortcut = KeyShortcut(event)
            if shortcut.keyCode == 53, shortcut.modifiers.isEmpty {
                stop()
            } else if shortcut.isUsable {
                stop()
                store.set(shortcut)
            } else {
                NSSound.beep()
            }
            return nil
        }
    }

    private func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        store.resume()
    }
}
