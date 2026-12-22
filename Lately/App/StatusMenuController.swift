import AppKit

/// Menu bar item used to trigger every island state while the app runs on mock data.
final class StatusMenuController: NSObject {
    private let model: IslandModel
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    init(model: IslandModel) {
        self.model = model
        super.init()
        statusItem.button?.image = NSImage(
            systemSymbolName: "capsule.tophalf.filled",
            accessibilityDescription: "Lately"
        )
        statusItem.menu = makeMenu()
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        let demo = NSMenuItem(title: "Play Demo", action: #selector(playDemo), keyEquivalent: "d")
        demo.target = self
        menu.addItem(demo)
        menu.addItem(.separator())
        for event in IslandEvent.allCases {
            let item = NSMenuItem(title: event.menuTitle, action: #selector(showEvent), keyEquivalent: "")
            item.target = self
            item.representedObject = event.rawValue
            menu.addItem(item)
        }
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit Lately",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        return menu
    }

    @objc private func playDemo() {
        model.playDemo()
    }

    @objc private func showEvent(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let event = IslandEvent(rawValue: rawValue) else { return }
        model.collapse()
        model.present(event)
    }
}
