import AppKit

final class StatusMenuController: NSObject {
    private let model: IslandModel
    private let hideItem = NSMenuItem(title: "", action: #selector(toggleHidden), keyEquivalent: "")
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    init(model: IslandModel) {
        self.model = model
        super.init()
        statusItem.button?.image = Self.icon
        statusItem.menu = makeMenu()
    }

    /// A small island and its reflection in the water. That is what the word means.
    private static let icon: NSImage = {
        let image = NSImage(size: NSSize(width: 22, height: 22), flipped: true) { _ in
            for line in [NSRect(x: 2.5, y: 4.5, width: 17, height: 7.5), NSRect(x: 5, y: 13.5, width: 12, height: 1.5), NSRect(x: 8, y: 16.5, width: 6, height: 1.5)] {
                NSBezierPath(roundedRect: line, xRadius: line.height / 2, yRadius: line.height / 2).fill()
            }
            return true
        }
        // macOS colors it for a dark or a light menu bar.
        image.isTemplate = true
        image.accessibilityDescription = "Holm"
        return image
    }()

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        add("Open Holm", #selector(openIsland), to: menu)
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
        menu.addItem(withTitle: "Quit Holm", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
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
