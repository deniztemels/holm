import AppKit

final class StatusMenuController: NSObject {
    private let model: IslandModel
    private let hideItem = NSMenuItem(title: "", action: #selector(toggleHidden), keyEquivalent: "")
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
        menu.delegate = self
        add("Open Lately", #selector(openIsland), to: menu)
        add("System Status", #selector(openSystem), to: menu)
        hideItem.target = self
        menu.addItem(hideItem)
        #if DEBUG
        let demo = NSMenu()
        // The menu works on the real model, which must keep its timer, shelf and settings.
        for scene in SnapshotScene.all where scene.setUp == nil && scene.droppedFiles.isEmpty {
            add(scene.name, #selector(showScene), to: demo).representedObject = scene.name
        }
        menu.addItem(withTitle: "Demo", action: nil, keyEquivalent: "").submenu = demo
        #endif
        menu.addItem(.separator())
        add("Settings…", #selector(openSettings), key: ",", to: menu).allowsAutomaticKeyEquivalentLocalization = false
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Lately", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        return menu
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, key: String = "", to menu: NSMenu) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func openIsland() { model.open() }

    @objc private func openSettings() { model.openSettings() }

    @objc private func toggleHidden() { model.isHidden ? model.unhide() : model.hide() }

    @objc private func openSystem() { model.open(.controls) }

    #if DEBUG
    @objc private func showScene(_ sender: NSMenuItem) {
        SnapshotScene.all.first { $0.name == sender.representedObject as? String }?.prepare(model)
    }
    #endif
}

extension StatusMenuController: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        hideItem.title = model.isHidden ? "Show the Island Again" : "Hide for 1 Hour"
    }
}
