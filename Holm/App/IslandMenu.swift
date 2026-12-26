import AppKit
import IslandCore

/// The menu of a right click on the island. Built anew every time, so it fits what goes on.
final class IslandMenu: NSObject {
    private let model: IslandModel

    init(model: IslandModel) {
        self.model = model
    }

    func show(with event: NSEvent, in view: NSView) {
        NSMenu.popUpContextMenu(makeMenu(), with: event, for: view)
    }

    func makeMenu() -> NSMenu {
        let menu = NSMenu()
        if model.isOpen, model.screen == .shelf, let file = model.shelf.hovered, model.shelf.files.contains(file) {
            addTools(for: file, to: menu)
            return menu
        }
        if model.isOpen, model.screen == .shelf, let text = model.shelf.hoveredText, model.shelf.items.contains(.text(text)) {
            add("Translate", "translate", to: menu) { $0.translate(text) }
            add("Copy", "doc.on.doc", to: menu) { $0.shelf.copy(text) }
            add("Remove from Shelf", "minus", to: menu) { $0.shelf.remove(.text(text)) }
            return menu
        }
        if model.isOpen, model.screen == .clipboard, let item = model.clipboard.hovered, case .text(let text) = item.content {
            add("Translate", "translate", to: menu) { $0.translate(text) }
            add("Copy Again", "doc.on.doc", to: menu) { $0.clipboard.copy(item.id) }
            add("Remove", "minus", to: menu) { $0.clipboard.remove(item) }
            return menu
        }
        if model.isOpen, model.screen == .calendar, let countdown = model.calendar.hovered {
            addCountdown(countdown, to: menu)
            return menu
        }
        // Starting another timer would replace the one that runs.
        if let timer = model.timer.timer, !timer.isFinished(at: .now) {
            if timer.isPaused {
                add("Resume Timer", "play.fill", to: menu) { $0.timer.resume() }
            } else {
                add("Pause Timer", "pause.fill", to: menu) { $0.timer.pause() }
            }
            add("End Timer", "xmark", to: menu) { $0.timer.stop() }
        } else if let pomodoro = model.timer.pomodoro {
            // A new timer would throw the finished rounds away.
            let name = pomodoro.next.isBreak ? "Start Break" : "Start Focus"
            add(name, pomodoro.next.isBreak ? "cup.and.saucer" : "timer", to: menu) { $0.timer.startNextPhase() }
            add("End Pomodoro", "xmark", to: menu) { $0.timer.stop() }
        } else {
            add("Start 5 Minutes", "timer", to: menu) { $0.timer.start(minutes: 5) }
            add("Start 25 Minutes", "timer", to: menu) { $0.timer.start(minutes: 25) }
            add("Start Pomodoro", "cup.and.saucer", to: menu) { $0.timer.startPomodoro() }
        }
        if let watch = model.stopwatch.watch {
            add(watch.isPaused ? "Resume Stopwatch" : "Pause Stopwatch", "stopwatch", to: menu) { $0.stopwatch.toggle() }
        } else {
            add("Start Stopwatch", "stopwatch", to: menu) { $0.stopwatch.toggle() }
        }
        add("New Reminder or Timer…", "square.and.pencil", to: menu) { $0.open(.quickEntry) }
        add("Speak a Reminder or Timer", "mic", to: menu) { $0.speakEntry() }
        addModes(to: menu)
        addSleepTimer(to: menu)
        addDisks(to: menu)
        menu.addItem(.separator())
        menu.addItem(makeAwakeItem())
        if model.keySounds.wasEverOn {
            let isOn = model.keySounds.settings.isOn
            add("Keyboard Sounds", "keyboard", to: menu) { $0.keySounds.turn(!isOn) }.state = isOn ? .on : .off
        }
        if model.isOpen, model.showsPages {
            let isPinned = model.isPinned
            add("Keep Open", "pin", to: menu) { isPinned ? $0.unpin() : $0.pin() }.state = isPinned ? .on : .off
        }
        add("Hide for 1 Hour", "eye.slash", to: menu) { $0.hide() }
        add("Settings…", "gearshape", to: menu) { $0.openSettings() }
        return menu
    }

    /// A right click on a file of the shelf is about that file.
    private func addTools(for file: URL, to menu: NSMenu) {
        let isPicture = FileTools.isPicture(file), isPDF = FileTools.isPDF(file)
        if TextReader.canRead(file) { add("Copy Text", "text.viewfinder", to: menu) { $0.shelf.copyText(in: file) } }
        if TextReader.canRead(file) { add("Translate Text", "translate", to: menu) { $0.translate(textIn: file) } }
        if isPicture || isPDF { add("Make Smaller", "arrow.down.right.and.arrow.up.left", to: menu) { $0.shelf.makeSmaller(file) } }
        if isPicture, !FileTools.isJPEG(file) { add("Convert to JPEG", "photo", to: menu) { $0.shelf.convertToJPEG(file) } }
        let count = model.shelf.pdfs.count
        if isPDF, count > 1 { add("Combine \(count) PDFs", "doc.on.doc", to: menu) { $0.shelf.combinePDFs(from: file) } }
        if menu.numberOfItems > 0 { menu.addItem(.separator()) }
        add("Preview", "eye", to: menu) { $0.shelf.preview(file) }
        add("Show in Finder", "magnifyingglass", to: menu) { $0.shelf.showInFinder(file) }
        add("Remove from Shelf", "minus", to: menu) { $0.shelf.remove(.file(file)) }
    }

    /// A right click on an event, or on the line that already counts its days.
    private func addCountdown(_ countdown: EventCountdown, to menu: NSMenu) {
        let calendar = model.calendar
        if calendar.isCounting(to: countdown) {
            add("Stop Counting Down", "minus", to: menu) { $0.calendar.toggle(countdown) }
        } else if calendar.countdowns.count < EventCountdown.limit {
            add("Count Down", "hourglass", to: menu) { $0.calendar.toggle(countdown) }
        } else {
            // Without an action it is gray.
            menu.addItem(withTitle: "Already Counting \(EventCountdown.limit) Events", action: nil, keyEquivalent: "")
        }
    }

    /// Only what the player tells, because a wrong check mark is worse than none.
    private func addModes(to menu: NSMenu) {
        let modes = model.music.modes
        guard let state = model.music.state else { return }
        menu.addItem(.separator())
        guard let player = state.player else { return }
        if let isShuffling = modes.isShuffling { add("Shuffle", "shuffle", to: menu) { $0.music.toggleShuffle() }.state = isShuffling ? .on : .off }
        guard let current = modes.repeats else { return }
        let item = menu.addItem(withTitle: "Repeat", action: nil, keyEquivalent: "")
        item.image = NSImage(systemSymbolName: "repeat", accessibilityDescription: nil)
        item.state = current == .off ? .off : .on
        let choices = NSMenu()
        for mode in PlayerModes.Repeat.choices(for: player) {
            add(mode.title, nil, to: choices) { $0.music.setRepeat(mode) }.state = mode == current ? .on : .off
        }
        item.submenu = choices
    }

    /// Beside shuffle and repeat, because it is about the same music.
    private func addSleepTimer(to menu: NSMenu) {
        let sleep = model.sleepTimer
        guard model.music.state != nil || sleep.choice != nil else { return }
        let title = switch sleep.choice {
        case nil: "Stop Music"
        case .endOfSong: "Music Stops After This Song"
        case .minutes: "Music Stops at \((sleep.end ?? .now).formatted(date: .omitted, time: .shortened))"
        }
        let item = menu.addItem(withTitle: title, action: nil, keyEquivalent: "")
        item.image = NSImage(systemSymbolName: "moon.zzz", accessibilityDescription: nil)
        item.state = sleep.choice == nil ? .off : .on
        let choices = NSMenu()
        for choice in SleepChoice.all where choice != .endOfSong || sleep.canWaitForSong || sleep.choice == .endOfSong {
            let isChosen = sleep.choice == choice
            // The one with the check mark turns it off again.
            add(choice.title, nil, to: choices) { isChosen ? $0.sleepTimer.stop() : $0.sleepTimer.start(choice) }.state = isChosen ? .on : .off
        }
        if sleep.choice != nil {
            choices.addItem(.separator())
            add("Turn Off", nil, to: choices) { $0.sleepTimer.stop() }
        }
        item.submenu = choices
    }

    /// The button beside a new disk is gone after a moment, but the disk is needed for longer.
    private func addDisks(to menu: NSMenu) {
        let disks = model.disks.disks
        guard !disks.isEmpty else { return }
        menu.addItem(.separator())
        if disks.count == 1 {
            add("Eject \(disks[0].name)", "eject", to: menu) { $0.disks.eject(disks[0].url) }
            return
        }
        let item = menu.addItem(withTitle: "Eject", action: nil, keyEquivalent: "")
        item.image = NSImage(systemSymbolName: "eject", accessibilityDescription: nil)
        let choices = NSMenu()
        for disk in disks { add(disk.name, nil, to: choices) { $0.disks.eject(disk.url) } }
        item.submenu = choices
    }

    private func makeAwakeItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Keep the Mac Awake", action: nil, keyEquivalent: "")
        item.image = NSImage(systemSymbolName: "lightbulb", accessibilityDescription: nil)
        item.state = model.awake.span == nil ? .off : .on
        let choices = NSMenu()
        for span in AwakeSpan.allCases {
            let isChosen = model.awake.span == span
            // The one with the check mark turns it off again.
            add(span.title, nil, to: choices) { isChosen ? $0.awake.stop() : $0.awake.start(span) }.state = isChosen ? .on : .off
        }
        if model.awake.span != nil {
            choices.addItem(.separator())
            add("Turn Off", nil, to: choices) { $0.awake.stop() }
        }
        item.submenu = choices
        return item
    }

    @discardableResult
    private func add(_ title: String, _ symbol: String?, to menu: NSMenu, action: @escaping (IslandModel) -> Void) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: #selector(run), keyEquivalent: "")
        item.target = self
        item.image = symbol.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) }
        item.representedObject = action
        return item
    }

    @objc private func run(_ sender: NSMenuItem) {
        (sender.representedObject as? (IslandModel) -> Void)?(model)
    }
}

private extension SleepChoice {
    var title: String {
        switch self {
        case .minutes(60): "In 1 Hour"
        case .minutes(let minutes): "In \(minutes) Minutes"
        case .endOfSong: "After This Song"
        }
    }
}

private extension AwakeSpan {
    var title: String {
        switch self {
        case .oneHour: "For 1 Hour"
        case .twoHours: "For 2 Hours"
        case .untilTurnedOff: "Until I Turn It Off"
        }
    }
}

private extension PlayerModes.Repeat {
    var title: String {
        switch self {
        case .off: "Off"
        case .all: "All"
        case .one: "This Song"
        }
    }
}
