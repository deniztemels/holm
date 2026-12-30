#if DEBUG
import IslandCore
import Quartz
import ScreenCaptureKit
import SwiftUI

/// Uses the island the way a person would and prints what came of it. Each trial has a launch argument of its own.
extension SnapshotRenderer {
    /// `-touch YES` scrolls a full day and reorders the Now page with real events.
    static func tryGestures(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
        let window = controller.window
        controller.simulatedPointer = CGPoint(x: window.frame.midX, y: window.frame.maxY - 100)
        model.calendar.show(MockData.week.filter { !Calendar.current.isDateInToday($0.start) }.map { event in
            var event = event
            let length = event.end.timeIntervalSince(event.start)
            event.start = .now + 600
            event.end = event.start + length
            return event
        }, access: .allowed)
        model.open(.calendar)
        try await Task.sleep(for: .seconds(1))
        try write(try await capture(camera), "scroll-before", folder)
        let scrollView = window.contentView.flatMap(firstScrollView)
        print("scroll view:", scrollView != nil, "at", scrollView?.contentView.bounds.minY ?? -1)
        // A wheel without phases, because a trackpad gesture is only tracked from the real event queue.
        for _ in 0..<4 {
            CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: -3, wheel2: 0, wheel3: 0)
                .flatMap(NSEvent.init(cgEvent:)).map { scrollView?.scrollWheel(with: $0) }
        }
        try await Task.sleep(for: .seconds(1))
        print("scrolled to", scrollView?.contentView.bounds.minY ?? -1, "page", model.page)
        try write(try await capture(camera), "scroll-after", folder)

        let before = model.preferences.home
        model.preferences.home = HomeList([.music, .timer, .system])
        model.open(.edit)
        try await Task.sleep(for: .seconds(1))
        let height = window.frame.height
        let from = 195.0, to = 103.0
        func mouse(_ type: NSEvent.EventType, _ y: Double, x: Double = 480) {
            NSEvent.mouseEvent(
                with: type, location: CGPoint(x: x, y: height - y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            ).map(window.sendEvent)
        }
        print("ignores mouse:", window.ignoresMouseEvents)
        mouse(.leftMouseDown, to, x: 160)
        try await Task.sleep(for: .seconds(0.1))
        mouse(.leftMouseUp, to, x: 160)
        try await Task.sleep(for: .seconds(0.6))
        print("after minus:", model.preferences.home.names)
        model.preferences.home = HomeList([.music, .timer, .system])
        try await Task.sleep(for: .seconds(0.6))
        mouse(.leftMouseDown, from)
        for step in 1...12 {
            mouse(.leftMouseDragged, from + (to - from) * Double(step) / 12)
            try await Task.sleep(for: .seconds(0.03))
            if step == 5 { try write(try await capture(camera), "reorder", folder) }
        }
        mouse(.leftMouseUp, to)
        print("reordered to", model.preferences.home.names)
        model.preferences.home = before

        MockData.fillControls(on: model)
        model.open(.controls)
        try await Task.sleep(for: .seconds(1))
        mouse(.leftMouseDown, 95, x: 320)
        mouse(.leftMouseUp, 95, x: 320)
        try await Task.sleep(for: .seconds(1))
        try write(try await capture(camera), "outputs-open", folder)

        model.timer.stop()
        model.calendar.show([], access: .allowed)
        MockData.play(on: model)
        model.preferences.home = HomeList([.timer])
        model.close()
        try await Task.sleep(for: .seconds(0.6))
        model.open()
        print("player without its module:", model.focus?.kind as Any, model.screen, model.showsPlayer)
        try await Task.sleep(for: .seconds(1))
        try write(try await capture(camera), "player-called", folder)
        model.preferences.home = before

        model.shelf.removeAll()
        model.open(.shelf)
        try await Task.sleep(for: .seconds(1))
        print("drop on open shelf:", drop([Bundle.main.bundleURL.appending(path: "Contents/MacOS", directoryHint: .isDirectory) as NSURL], on: window))
        print("shelf holds folders:", model.shelf.files.map(\.hasDirectoryPath), "still open:", model.isOpen)

        model.shelf.removeAll()
        model.shelf.add([
            .text("One line"), .file(Bundle.main.bundleURL), .link(URL(string: "https://www.example.com/a")!, title: "A page"), .text("Another line"),
            .file(Bundle.main.bundleURL.appending(path: "Contents/Info.plist"))
        ])
        try await Task.sleep(for: .seconds(0.5))
        NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: .command, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
            context: nil, characters: "c", charactersIgnoringModifiers: "c", isARepeat: false, keyCode: 8
        ).map { print("command C taken:", window.performKeyEquivalent(with: $0)) }
        let copied = NSPasteboard(name: .init("\(ownName).copies")).pasteboardItems ?? []
        print("copied files:", copied.compactMap { $0.string(forType: .fileURL) }.count, "text:", copied.last?.string(forType: .string)?.split(separator: "\n") ?? [])
        try await Task.sleep(for: .seconds(0.4))
        try write(try await capture(camera), "copied-all", folder)

        func press(_ key: SnapshotScene.Key, times: Int = 1) async throws {
            for _ in 0..<times {
                type(key, into: window)
                try await Task.sleep(for: .seconds(0.12))
            }
        }
        model.open(.home)
        try await Task.sleep(for: .seconds(0.8))
        try await press(.right)
        print("arrow right leads to", model.page)
        try await press(.left, times: 2)
        print("and back, one further than there is:", model.page, "gives way by", model.motion.page.value)
        try await press(.right, times: 9)
        print("to the end:", model.page)
        try await Task.sleep(for: .seconds(0.8))
        print("rests at", model.motion.page.value, "swiping:", model.isSwiping, "mounted:", model.mounted.count)
        model.open(.quickEntry)
        try await Task.sleep(for: .seconds(0.5))
        try await press(.left)
        print("in a line for something new it stays:", model.screen)

        // A level is smaller than the quick look, and the pointer that called it must not count as gone.
        controller.simulatedPointer = SnapshotScene.away
        model.close()
        model.audio.show(MockData.outputs, volume: 0.4)
        model.timer.stop()
        model.preferences.hoverAction = .peek
        try await Task.sleep(for: .seconds(0.7))
        controller.simulatedPointer = CGPoint(x: window.frame.midX - 20, y: window.frame.maxY - 20)
        try await Task.sleep(for: .seconds(0.7))
        print("quick look before the level:", model.phase, model.preferences.hoverAction)
        controller.simulatedPointer = CGPoint(x: window.frame.midX - 130, y: window.frame.maxY - 40)
        for step in 0..<4 {
            model.perform(ClosedGesture.Event.level(6))
            try await Task.sleep(for: .seconds(0.1))
            controller.simulatedPointer = CGPoint(x: window.frame.midX - 130 - Double(step), y: window.frame.maxY - 40)
        }
        try await Task.sleep(for: .seconds(0.3))
        print("level under a pointer:", model.phase, model.shownLevel as Any, "takes scrolling:", !window.ignoresMouseEvents)
        try await Task.sleep(for: .seconds(1.6))
        print("after it:", model.phase, model.shownLevel as Any)
        controller.simulatedPointer = SnapshotScene.away
        try await Task.sleep(for: .seconds(0.6))
        print("pointer gone:", model.phase)
    }

    /// Two fingers over a place of the island, five steps long. Through the queue, because some views ask which event is on its way.
    static func scroll(_ step: CGSize, at place: CGPoint, in window: NSWindow) async throws {
        // Events that were made here have no window, so somebody has to hand them over.
        let watch = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            guard event.window == nil else { return event }
            window.sendEvent(event)
            return nil
        }
        defer { watch.map(NSEvent.removeMonitor) }
        for phase in [Int64(1), 2, 2, 2, 2, 4] {
            guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0, wheel2: 0, wheel3: 0) else { continue }
            // Without a window the place counts from the corner of the screen.
            event.location = CGPoint(x: place.x, y: (NSScreen.screens.first?.frame.height ?? 0) - place.y)
            event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
            event.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
            event.setDoubleValueField(.scrollWheelEventPointDeltaAxis1, value: phase == 4 ? 0 : step.height)
            event.setDoubleValueField(.scrollWheelEventPointDeltaAxis2, value: phase == 4 ? 0 : step.width)
            if let event = NSEvent(cgEvent: event) { NSApp.postEvent(event, atStart: false) }
            try await Task.sleep(for: .seconds(0.03))
        }
    }

    /// `-saved YES` writes a shelf with real files, moves one of them and reads it again. Drags everything onto a board of its own.
    static func trySavedShelf(_ folder: URL) async throws {
        let place = folder.appending(path: "saved-\(UUID().uuidString)"), files = FileManager.default
        try files.createDirectory(at: place.appending(path: "later"), withIntermediateDirectories: true)
        let names = ["one.txt", "two.txt"], urls = names.map { place.appending(path: $0) }
        for url in urls { try Data(url.lastPathComponent.utf8).write(to: url) }
        let file = place.appending(path: "shelf.plist")
        let store = ShelfStore(board: NSPasteboard(name: .init("saved")), file: ShelfFile(url: file))
        await store.restore(readsScreenshots: false)
        store.add(urls.map { .file($0.standardizedFileURL) } + [.text("words"), .link(URL(string: "https://example.com")!, title: nil)])
        try await Task.sleep(for: .seconds(1.4))
        try files.moveItem(at: urls[1], to: place.appending(path: "later/renamed.txt"))
        try files.removeItem(at: urls[0])
        let next = ShelfStore(board: NSPasteboard(name: .init("saved")), file: ShelfFile(url: file))
        await next.restore(readsScreenshots: false)
        await next.checkFiles()
        let rights = try files.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int ?? 0
        print("saved:", next.items.map(\.title), "missing:", next.missing.map(\.lastPathComponent), "rights:", String(rights, radix: 8))
        let view = ShelfDragView()
        view.items = next.present
        let board = NSPasteboard(name: .init("saved"))
        board.clearContents()
        board.writeObjects(view.draggedItems(at: .zero).compactMap { $0.item as? any NSPasteboardWriting })
        print("dragged:", board.pasteboardItems?.map { $0.types.first?.rawValue ?? "-" } ?? [])
        board.releaseGlobally()
        next.removeAll()
        try await Task.sleep(for: .seconds(1.4))
        print("emptied:", !files.fileExists(atPath: file.path))
    }

    /// `-speech <folder>` listens to files instead of the microphone.
    static func trySpeech(_ model: IslandModel, _ camera: Camera, _ folder: URL) async throws {
        let place = URL(filePath: UserDefaults.standard.string(forKey: "speech") ?? "")
        for file in try FileManager.default.contentsOfDirectory(at: place, includingPropertiesForKeys: nil).sorted(by: { $0.path < $1.path }) where file.pathExtension == "aiff" {
            model.open(.quickEntry)
            model.quickEntry.clear()
            var steps: [String] = []
            model.dictation.onText = { steps.append($0); model.quickEntry.write($0) }
            let start = Date.now
            model.dictation.hear(file)
            while model.dictation.isOn, Date.now.timeIntervalSince(start) < 15 { try await Task.sleep(for: .seconds(0.05)) }
            print("speech \(file.lastPathComponent): \(model.dictation.state) «\(model.quickEntry.text)» \(String(describing: model.quickEntry.entry?.meaning)) steps: \(steps)")
            if steps.count > 2, model.canAdd(model.quickEntry.entry) {
                try await Task.sleep(for: .seconds(0.5))
                try write(try await capture(camera), "spoken-\(file.deletingPathExtension().lastPathComponent)", folder)
            }
            model.close()
            try await Task.sleep(for: .seconds(0.4))
        }
    }

    /// `-bell YES` films the end of a timer and of a focus. Without a sound.
    static func tryBell(_ model: IslandModel, _ camera: Camera, _ folder: URL) async throws {
        model.preferences.playsSound = false
        for (name, pomodoro) in [("timer", nil), ("focus", Pomodoro(plan: .classic))] {
            model.timer.show(CountdownTimer(minutes: 25, startingAt: .now - 1499), pomodoro)
            try await Task.sleep(for: .seconds(1.1))
            try await film("bell-\(name)", camera, folder, height: 130, seconds: 1.9, every: 4)
            model.close()
            try await Task.sleep(for: .seconds(0.2))
            try await film("bell-\(name)-closed", camera, folder, height: 80, seconds: 1.5, every: 6)
            model.timer.stop()
            try await Task.sleep(for: .seconds(1))
        }
    }

    /// `-power YES` films the charger and the low battery.
    static func tryPower(_ model: IslandModel, _ camera: Camera, _ folder: URL) async throws {
        for (name, notice) in [
            ("charger", Activity(id: "power", kind: .powerConnected, title: "Plugged in", detail: "Charging", badge: "68%", progress: 0.68)),
            ("low", Activity(id: "power-low", kind: .batteryLow, title: "Low Battery", detail: "40m left", badge: "20%", progress: 0.2))
        ] {
            model.close()
            try await Task.sleep(for: .seconds(1))
            model.notify(notice, for: 6)
            try await film("power-\(name)", camera, folder, height: 130, seconds: 2.4, every: 4)
            model.close()
        }
    }

    /// `-month YES` turns the month with two fingers, opens an event and goes back.
    static func tryMonth(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
        let window = controller.window
        controller.simulatedPointer = CGPoint(x: window.frame.midX, y: window.frame.maxY - 100)
        model.calendar.show(MockData.week, access: .allowed)
        model.open(.calendar)
        try await film("month-open", camera, folder, height: 640, seconds: 0.7, every: 3)
        func tell(_ step: String) {
            print("month \(step): \(model.calendar.month?.start.formatted(.iso8601.year().month()) ?? "none"), detail \(model.calendar.detail?.title ?? "none"), page \(model.page), open \(model.isOpen)")
        }
        tell("opened")
        let grid = CGPoint(x: 380, y: window.frame.height - 130)
        try await scroll(CGSize(width: 0, height: -20), at: grid, in: window)
        try await film("month-later", camera, folder, height: 640, seconds: 0.5, every: 2)
        tell("up with two fingers")
        try await scroll(CGSize(width: 0, height: 20), at: grid, in: window)
        try await Task.sleep(for: .seconds(0.8))
        tell("down with two fingers")
        for kind in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            NSEvent.mouseEvent(
                with: kind, location: CGPoint(x: 200, y: window.frame.height - 240), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            ).map(window.sendEvent)
        }
        try await film("month-detail", camera, folder, height: 760, seconds: 0.6, every: 3)
        tell("clicked an event")
        try write(try await capture(camera), "month-detail", folder)
        type(.escape, into: window)
        try await Task.sleep(for: .seconds(0.6))
        tell("escape")
        try await scroll(CGSize(width: -40, height: 0), at: grid, in: window)
        try await Task.sleep(for: .seconds(0.8))
        tell("sideways")
        type(.escape, into: window)
    }

    /// `-ruler YES` drags, throws, clicks and scrolls the ruler of the timer and moves it with keys.
    static func tryRuler(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
        let window = controller.window
        controller.simulatedPointer = CGPoint(x: window.frame.midX, y: window.frame.maxY - 100)
        model.timer.stop()
        model.timer.customMinutes = 15
        model.open(.timer)
        try await Task.sleep(for: .seconds(1))
        let y = window.frame.height - 100
        func mouse(_ type: NSEvent.EventType, x: Double) {
            NSEvent.mouseEvent(
                with: type, location: CGPoint(x: x, y: y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            ).map(window.sendEvent)
        }
        func tell(_ step: String) { print("ruler \(step): \(model.timer.customMinutes) min, page \(model.page)") }
        mouse(.leftMouseDown, x: 320)
        for step in 1...10 {
            mouse(.leftMouseDragged, x: 320 - Double(step) * 11.5)
            try await Task.sleep(for: .seconds(0.03))
        }
        tell("dragged by ten")
        try await Task.sleep(for: .seconds(0.3))
        mouse(.leftMouseUp, x: 320 - 115)
        try await Task.sleep(for: .seconds(0.8))
        tell("let go at rest")
        mouse(.leftMouseDown, x: 320 + 57.5)
        mouse(.leftMouseUp, x: 320 + 57.5)
        try await Task.sleep(for: .seconds(0.7))
        tell("clicked five to the right")
        mouse(.leftMouseDown, x: 200)
        for step in 1...4 {
            mouse(.leftMouseDragged, x: 200 + Double(step) * 60)
            try await Task.sleep(for: .seconds(0.016))
        }
        mouse(.leftMouseUp, x: 440)
        try await film("ruler", camera, folder, height: 420, seconds: 0.8, every: 2)
        tell("thrown to the beginning")
        try await Task.sleep(for: .seconds(0.4))
        for (index, key) in [SnapshotScene.Key.right, .right, .left, .tab].enumerated() {
            type(key, into: window)
            try await Task.sleep(for: .seconds(0.3))
            tell("key \(index)")
            try write(try await capture(camera), "key-\(index)", folder)
        }
        tell("keys: two up, one down, away")
        // Through the queue and with a place, because the ruler asks where the event on its way is.
        let from = model.timer.customMinutes
        try await scroll(CGSize(width: -30, height: 0), at: CGPoint(x: 320, y: y), in: window)
        try await Task.sleep(for: .seconds(0.8))
        tell("scrolled from \(from)")
        type(.escape, into: window)
        // An island that only opened for the pointer closes when it leaves, but not while a button is held.
        let outside = CGPoint(x: window.frame.midX, y: window.frame.minY - 200)
        controller.simulatedPointer = outside
        model.preferences.hoverAction = .open
        try await Task.sleep(for: .seconds(1))
        controller.simulatedPointer = CGPoint(x: window.frame.midX, y: window.frame.maxY - 15)
        try await Task.sleep(for: .seconds(1))
        print("ruler hover opened:", model.isOpen)
        mouse(.leftMouseDown, x: 320)
        controller.simulatedPointer = outside
        try await Task.sleep(for: .seconds(1))
        print("ruler held outside, still open:", model.isOpen)
        mouse(.leftMouseUp, x: 320)
        try await Task.sleep(for: .seconds(1))
        print("ruler let go outside, still open:", model.isOpen)
    }

    static func firstScrollView(in view: NSView) -> NSScrollView? {
        view as? NSScrollView ?? view.subviews.lazy.compactMap(firstScrollView).first
    }

    /// `-downloads <folder>` takes a picture whenever the island changes, while a browser puts something there.
    static func followDownloads(_ model: IslandModel, _ camera: Camera, _ folder: URL) async throws {
        model.close()
        model.showDownloads(true)
        var last: [String] = []
        for step in 0..<50 {
            try await Task.sleep(for: .seconds(0.5))
            let now = [model.activities.first?.badge ?? "-", model.phase == .announcement ? model.announced?.title ?? "" : ""]
            guard now != last else { continue }
            last = now
            print("downloads \(model.downloads.state) \(Double(step) / 2) \(now)")
            try write(try await capture(camera), "live-download-\(step)", folder)
        }
    }

    /// `-sleep YES` lets the sleep timer turn the real volume down and up again, while only sample music plays.
    static func trySleepTimer(_ model: IslandModel) async throws {
        func tell(_ step: String) {
            print("sleep \(step): volume=\(model.audio.volume.map { String(format: "%.3f", $0) } ?? "-") plays=\(model.music.state?.isPlaying == true) choice=\(model.sleepTimer.choice as Any) phase=\(model.phase) level=\(model.shownLevel as Any)")
        }
        model.close()
        model.music.show(MockData.song)
        model.audio.start()
        describe(IslandMenu(model: model).makeMenu())
        tell("start")
        model.sleepTimer.rehearse(seconds: SleepFade.duration + 1)
        for _ in 0..<5 {
            try await Task.sleep(for: .seconds(2.8))
            tell("fades")
        }
        try await Task.sleep(for: .seconds(1.5))
        tell("done")
        model.music.show(MockData.song)
        model.sleepTimer.rehearse(seconds: SleepFade.duration)
        try await Task.sleep(for: .seconds(6))
        tell("half")
        model.sleepTimer.stop()
        tell("turned off")
        model.music.show(MockData.song)
        model.sleepTimer.rehearse(seconds: SleepFade.duration)
        try await Task.sleep(for: .seconds(5))
        let before = model.audio.volume
        model.audio.setVolume(0.25)
        try await Task.sleep(for: .seconds(1))
        tell("moved by hand from \(before ?? 0)")
        try await Task.sleep(for: .seconds(2))
        tell("after that")
        model.sleepTimer.stop()
        var song = MockData.song
        song.position = 248
        model.music.show(nil)
        model.music.show(song)
        model.sleepTimer.start(.endOfSong)
        describe(IslandMenu(model: model).makeMenu())
        try await Task.sleep(for: .seconds(1.5))
        tell("before the end of the song")
        try await Task.sleep(for: .seconds(2))
        tell("after it")
    }

    /// `-lockscreen YES` shows the card above everything, but on the desktop. Nobody's Mac is locked for this.
    static func tryLockScreen(_ model: IslandModel, _ folder: URL) async throws {
        let player = LockScreenPlayer(model: model)
        model.music.show(MockData.song, image: MockData.covers[0])
        player.lockChanged(true)
        print("lockscreen turned off: window=\(player.shownWindow != nil)")
        model.preferences.showsLockScreenPlayer = true
        player.lockChanged(true)
        try await Task.sleep(for: .seconds(1))
        print("lockscreen space=\(LockScreenSpace.shared != nil) window=\(player.shownWindow != nil)")
        guard let window = player.shownWindow else { return }
        window.makeKey()
        print("lockscreen key=\(window.isKeyWindow) visible=\(window.occlusionState.contains(.visible)) frame=\(window.frame)")
        let content = try await SCShareableContent.currentProcess
        if let shared = content.windows.first(where: { Int($0.windowID) == window.windowNumber }) {
            let configuration = SCStreamConfiguration()
            configuration.width = Int(window.frame.width) * 2
            configuration.height = Int(window.frame.height) * 2
            try write(try await SCScreenshotManager.captureImage(contentFilter: SCContentFilter(desktopIndependentWindow: shared), configuration: configuration), "lockscreen", folder)
        }
        player.lockChanged(false)
        print("lockscreen after unlocking: window=\(player.shownWindow != nil)")
        model.music.show(nil)
        player.lockChanged(true)
        print("lockscreen without music: window=\(player.shownWindow != nil)")
    }

    /// `-clipboard YES` fills the page and tells how long it holds up everything else. Its window is invisible and takes no keys.
    static func weighClipboard(_ model: IslandModel) async {
        func processorTime() -> Double {
            var usage = rusage()
            getrusage(RUSAGE_SELF, &usage)
            return Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) * 1000 + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1000
        }
        func text(_ index: Int, words: Int) -> ClipboardItem {
            let text = "\n  Copy \(index) " + String(repeating: "Güneş ığdır'a doğru çöküyor. ", count: words / 4)
            return ClipboardItem(content: .text(text), parts: [[ClipboardFormat.text: Data(text.utf8)]], source: "Notes")
        }
        var short = ClipboardHistory()
        for index in 0..<40 {
            short.add(text(index, words: 8))
            if index < 20 { short.togglePin(short.items[0].id) }
        }
        var long = ClipboardHistory()
        for index in 0..<20 { long.add(text(index, words: 40_000)) }
        let picture = NSImage(size: CGSize(width: 1400, height: 900), flipped: false) { area in
            // Many edges, like a real picture of the screen.
            for index in 0..<6000 {
                NSColor(hue: Double(index % 97) / 97, saturation: 0.6, brightness: 0.8, alpha: 1).setFill()
                CGRect(x: Double(index * 37 % 1400), y: Double(index * 53 % 900), width: 23, height: 17).intersection(area).fill()
            }
            return true
        }.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:))?.representation(using: .png, properties: [:])

        let store = model.clipboard, board = clipboardBoard
        // The first round also loads fonts and symbols, so it says nothing.
        for (name, history) in [("warm-up", short), ("short", short), ("long", long)] {
            let window = NSPanel(contentRect: CGRect(x: 100, y: 200, width: 480, height: 460), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.alphaValue = 0
            window.ignoresMouseEvents = true
            window.orderFrontRegardless()
            store.show(history)

            /// The longest time nothing else got its turn, and what all of it cost.
            func weigh(_ step: String, times: Int = 1, _ body: (Int) -> Void) async {
                try? await Task.sleep(for: .seconds(0.6))
                var last = CACurrentMediaTime(), longest = 0.0
                let beat = Timer(timeInterval: 0.002, repeats: true) { _ in
                    MainActor.assumeIsolated {
                        let now = CACurrentMediaTime()
                        longest = max(longest, now - last)
                        last = now
                    }
                }
                RunLoop.main.add(beat, forMode: .common)
                let before = processorTime()
                for index in 0..<times {
                    body(index)
                    try? await Task.sleep(for: .seconds(1.0 / 60))
                }
                if times == 1 { try? await Task.sleep(for: .seconds(0.8)) }
                beat.invalidate()
                print("clipboard \(name) \(step): longest \(Int(longest * 1000)) ms, \(String(format: "%.1f", (processorTime() - before) / Double(times))) ms of work each")
            }

            await weigh("open") { _ in
                window.contentView = NSHostingView(rootView: OpenPage(model: model).environment(\.colorScheme, .dark))
            }
            let scroll = window.contentView.flatMap(firstScrollView)
            await weigh("scroll", times: 120) { index in
                let y = Double(index < 60 ? index : 120 - index) * 9
                scroll?.contentView.scroll(to: CGPoint(x: 0, y: y))
                scroll.map { $0.reflectScrolledClipView($0.contentView) }
            }
            for letter in ["c", "o"] { await weigh("type \(letter)") { _ in _ = store.type(letter) } }
            await weigh("end search") { _ in store.endSearch() }
            await weigh("copy again") { _ in store.copy(store.found[5]) }
            await weigh("new text") { _ in
                board.clearContents()
                board.setString("Something new", forType: .string)
                store.look()
            }
            await weigh("new picture") { _ in
                board.clearContents()
                board.setData(picture, forType: .png)
                store.look()
            }
            await weigh("remove all") { _ in store.removeAll() }
            window.close()
        }
        board.releaseGlobally()
    }

    /// `-countdown YES` moves the pointer over events and uses the menu of a right click there.
    static func tryCountdown(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ defaults: UserDefaults, _ folder: URL) async throws {
        let window = controller.window
        func point(_ x: Double, _ y: Double) async throws {
            for shift in [1.0, 0] {
                NSEvent.mouseEvent(
                    with: .mouseMoved, location: CGPoint(x: window.frame.width / 2 + x + shift, y: window.frame.height - y), modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 0, pressure: 0
                ).map(window.sendEvent)
                try await Task.sleep(for: .seconds(0.15))
            }
            print("countdown at \(Int(x)),\(Int(y)): \(model.calendar.hovered?.title ?? "-")")
        }
        func choose() {
            // An item does not keep its target.
            let owner = IslandMenu(model: model), menu = owner.makeMenu()
            describe(menu)
            if menu.items.count == 1, let item = menu.items.first, let action = item.action { _ = owner.perform(action, with: item) }
            print("countdown list: \(model.calendar.countdowns.map(\.title))")
        }
        model.close()
        model.calendar.show([], access: .allowed)
        model.calendar.show([])
        model.reminders.show([], access: .allowed)
        // Tomorrow has more than fits, and three of them are counted.
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now))!
        model.calendar.show(["One", "Two", "Three", "Four"].enumerated().map { index, title in
            CalendarEvent(id: title, title: title, start: tomorrow + Double(index + 9) * 3600, end: tomorrow + Double(index + 10) * 3600)
        } + MockData.week.prefix(1), access: .allowed)
        model.open(.calendar)
        try await Task.sleep(for: .seconds(1))
        let top = model.layout.gap + model.layout.topInset
        try await point(-60, top + 120)
        describe(IslandMenu(model: model).makeMenu())
        for key in [SnapshotScene.Key.tab, .tab, .space] { type(key, into: window) }
        try await Task.sleep(for: .seconds(1))
        for y in [168.0, 216, 264] {
            try await point(-60, top + y)
            choose()
            if y == 168 {
                // How the line comes.
                for step in 0..<5 { try write(try await capture(camera), "countdown-comes-\(step)", folder) }
            }
            try await Task.sleep(for: .seconds(0.6))
        }
        let kept = CalendarStore(isLive: false, defaults: defaults)
        print("countdown after a launch: \(kept.countdowns.map(\.title))")
        model.calendar.hovered = EventCountdown(model.calendar.events[3])
        choose()
        try await point(-60, top + 168)
        choose()
        try await Task.sleep(for: .seconds(0.6))
        // The first line below the plan.
        try await point(-60, top + 335)
        choose()
        try await Task.sleep(for: .seconds(0.6))
        try write(try await capture(camera), "countdown-end", folder)
        model.open(.home)
        try await Task.sleep(for: .seconds(0.6))
        print("countdown on another page: \(model.calendar.hovered?.title ?? "-")")
    }

    /// `-cost <seconds>` says what a scene costs while nobody touches it, and what the pointer costs on its way across the screen.
    static func weigh(_ name: String, _ controller: IslandController) async throws {
        let seconds = UserDefaults.standard.double(forKey: "cost")
        guard seconds > 0 else { return }
        // The movement into the scene and its picture do not count.
        try await Task.sleep(for: .seconds(1.5))
        let start = processorTime()
        try await Task.sleep(for: .seconds(seconds))
        let load = (processorTime() - start) / seconds * 100
        let moves = 2000
        let before = processorTime()
        for move in 0..<moves { controller.simulatedPointer = CGPoint(x: -10_000 - Double(move % 2), y: 200) }
        let pointer = (processorTime() - before) / Double(moves) * 1_000_000
        print("cost \(name): \(String(format: "%.2f %% of a core, %.1f µs for a move of the pointer", load, pointer))")
    }

    /// `-stress <rounds>` uses everything over and over. The memory must not keep growing.
    static func stress(_ model: IslandModel, rounds: Int) async throws {
        func memory() -> Double {
            var info = task_vm_info_data_t()
            var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
            let result = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
            }
            return result == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : -1
        }
        let only = UserDefaults.standard.string(forKey: "part")
        func part(_ name: String, _ body: (Int) async throws -> Void) async throws {
            guard only == nil || only == name else { return }
            var marks = [memory()]
            for round in 0..<rounds {
                try await body(round)
                if (round + 1) % max(rounds / 5, 1) == 0 { marks.append(memory()) }
            }
            // Closed and at rest it should give most of it back.
            model.close()
            try await Task.sleep(for: .seconds(8))
            marks.append(memory())
            print("stress \(name): \(marks.map { String(format: "%.0f", $0) }.joined(separator: " ")) MB")
        }
        MockData.play(on: model)
        model.calendar.show(MockData.week, access: .allowed)
        model.reminders.show(MockData.reminders, access: .allowed)
        model.shelf.add(MockData.files.map(ShelfItem.file))
        try await part("pages") { _ in
            for screen in [IslandScreen.home, .calendar, .shelf, .clipboard, .controls, .timer, .quickEntry, .lyrics] {
                model.open(screen)
                try await Task.sleep(for: .seconds(0.12))
            }
            model.close()
            try await Task.sleep(for: .seconds(0.15))
        }
        try await part("notices") { round in
            model.notify(Activity(id: "stress-\(round)", kind: .connectionLost, title: "No internet"), for: 0.1)
            try await Task.sleep(for: .seconds(0.25))
        }
        try await part("songs") { round in
            var song = MockData.song
            song.title = "Song \(round)"
            model.music.show(song, image: MockData.covers[round % MockData.covers.count])
            try await Task.sleep(for: .seconds(0.12))
        }
        try await part("text") { _ in
            _ = await TextReader.text(in: MockData.files[1])
        }
        try await part("countdown") { round in
            model.open(.calendar)
            model.calendar.toggle(MockData.exam("Exam", in: 12, .systemBlue))
            try await Task.sleep(for: .seconds(0.12))
        }
    }

    /// `-text YES` takes the words out of a screenshot with a real click, and looks at the menu of a file.
    static func tryText(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
        let board = NSPasteboard(name: .init("\(ownName).copies"))
        func picture(_ name: String, _ text: String) throws -> URL {
            let image = NSImage(size: CGSize(width: 700, height: 300), flipped: true) { area in
                NSColor.white.setFill()
                area.fill()
                (text as NSString).draw(in: area.insetBy(dx: 40, dy: 40), withAttributes: [.font: NSFont.systemFont(ofSize: 28), .foregroundColor: NSColor.black])
                return true
            }
            let url = folder.appending(path: name)
            guard let picture = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { throw CocoaError(.featureUnsupported) }
            try NSBitmapImageRep(cgImage: picture).representation(using: .png, properties: [:])?.write(to: url)
            return url.standardizedFileURL
        }
        func click(x: Double, y: Double) {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                NSEvent.mouseEvent(
                    with: type, location: CGPoint(x: controller.window.frame.width / 2 + x, y: controller.window.frame.height - y), modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: controller.window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
                ).map(controller.window.sendEvent)
            }
        }
        let words = try picture("words.png", "Güneş ığdır'a doğru çöküyor.\nToplam 1.250,50 TL"), blank = try picture("blank.png", "")
        model.shelf.removeAll()
        model.close()
        for (index, url) in [words, blank].enumerated() {
            board.clearContents()
            try await Task.sleep(for: .seconds(0.8))
            model.screenshots.onNew?(url)
            try await Task.sleep(for: .seconds(1))
            try Self.write(try await capture(camera), "text-\(index)-before", folder)
            click(x: model.layout.target.width / 2 - 28, y: model.layout.gap + model.layout.topInset + 30)
            try await Task.sleep(for: .seconds(1.2))
            try Self.write(try await capture(camera), "text-\(index)-after", folder)
            print("text: \(model.phase) \(model.shelf.note?.text ?? "-") board=\(board.string(forType: .string) ?? "-")")
            model.close()
        }
        model.open(.shelf)
        try await Task.sleep(for: .seconds(1))
        model.shelf.hovered = words
        describe(IslandMenu(model: model).makeMenu())
        model.shelf.copyText(in: words)
        try await Task.sleep(for: .seconds(0.7))
        try Self.write(try await capture(camera), "text-shelf", folder)
        try await Task.sleep(for: .seconds(2))
        print("text: note gone=\(model.shelf.note == nil)")
        // More than fit, with two PDFs among them. The new file comes last.
        let pages = try ["one.pdf", "two.pdf"].map { name in
            let url = folder.appending(path: name).standardizedFileURL
            let document = PDFDocument()
            guard let page = NSImage(contentsOf: words).flatMap(PDFPage.init) else { throw CocoaError(.featureUnsupported) }
            document.insert(page, at: 0)
            document.write(to: url)
            return url
        }
        model.shelf.add(pages.map(ShelfItem.file) + MockData.files.map(ShelfItem.file))
        try await Task.sleep(for: .seconds(1))
        try Self.write(try await capture(camera), "tools-long", folder)
        model.shelf.hovered = pages[0]
        describe(IslandMenu(model: model).makeMenu())
        model.shelf.combinePDFs(from: pages[0])
        try await Task.sleep(for: .seconds(1.5))
        try Self.write(try await capture(camera), "tools-combined", folder)
        model.shelf.makeSmaller(words)
        try await Task.sleep(for: .seconds(1.5))
        try Self.write(try await capture(camera), "tools-small", folder)
        print("text: \(model.shelf.files.map(\.lastPathComponent)) \(model.shelf.note?.text ?? "-")")
        model.shelf.removeAll()
    }

    /// `-entry YES` types reminders and a timer with real keys, and leaves the line in every way there is.
    static func tryEntry(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
        func write(_ text: String) {
            for letter in text { press(String(letter), code: 0, into: controller.window) }
        }
        func tell(_ step: String) async throws {
            try await Task.sleep(for: .seconds(0.5))
            print("entry \(step): open=\(model.isOpen) screen=\(model.screen) text=\"\(model.quickEntry.text)\" \(model.quickEntry.state) reminders=\(model.reminders.reminders.map(\.title)) timer=\(model.timer.timer?.duration ?? 0)")
        }
        model.timer.stop()
        model.reminders.show([], access: .allowed)
        model.open(.calendar)
        try await Task.sleep(for: .seconds(1))
        write("s")
        try await film("40-entry", camera, folder)
        write("üt al yarın 9'da")
        try await tell("typed")
        type(.escape, into: controller.window)
        try await tell("escape")
        write("ab")
        for _ in 0..<3 { press("\u{7F}", code: 51, into: controller.window) }
        try await tell("deleted")
        write(" ")
        try await tell("space alone")
        write("süt al yarın 9'da")
        type(.enter, into: controller.window)
        type(.enter, into: controller.window)
        try await tell("return twice")
        try await Task.sleep(for: .seconds(1.5))
        try await tell("later")
        model.open(.home)
        write("yarın")
        type(.enter, into: controller.window)
        try await tell("no title")
        model.close()
        try await tell("closed")
        model.open(.timer)
        write("25 dk")
        type(.enter, into: controller.window)
        try await film("41-entry-timer", camera, folder, height: 200)
        try await tell("timer")
        model.open(.home)
        write("5 dk")
        try await Task.sleep(for: .seconds(0.6))
        try Self.write(try await capture(camera), "entry-replaces", folder)
        model.reminders.show([], access: .denied)
        model.open(.home)
        write("x")
        type(.enter, into: controller.window)
        try await tell("denied")
        model.open(.clipboard)
        write("a")
        try await tell("clipboard")
        model.timer.stop()
    }

    /// Space on a file, and space again in the preview.
    static func tryPreview(_ model: IslandModel, _ controller: IslandController) async throws {
        model.shelf.removeAll()
        model.shelf.add([.text("Some text"), .file(MockData.files[1]), .file(MockData.files[0])])
        model.open(.shelf)
        try await Task.sleep(for: .seconds(1.2))
        model.shelf.hovered = model.shelf.files.first
        type(.space, into: controller.window)
        try await Task.sleep(for: .seconds(1.5))
        guard let panel = QLPreviewPanel.shared() else { return }
        print("preview visible=\(panel.isVisible) key=\(panel.isKeyWindow) shows=\(panel.currentPreviewItem?.previewItemURL?.lastPathComponent ?? "-") items=\(panel.dataSource?.numberOfPreviewItems(in: panel) ?? 0) island open=\(model.isOpen)")
        model.shelf.hovered = nil
        type(.down, into: controller.window)
        try await Task.sleep(for: .seconds(0.6))
        print("after arrow shows=\(panel.currentPreviewItem?.previewItemURL?.lastPathComponent ?? "-")")
        type(.space, into: controller.window)
        try await Task.sleep(for: .seconds(1))
        print("after space visible=\(panel.isVisible) island open=\(model.isOpen) key=\(controller.window.isKeyWindow)")
        model.shelf.hovered = model.shelf.files.last
        type(.space, into: controller.window)
        try await Task.sleep(for: .seconds(1))
        print("again shows=\(panel.currentPreviewItem?.previewItemURL?.lastPathComponent ?? "-") visible=\(panel.isVisible)")
        type(.escape, into: controller.window)
        try await Task.sleep(for: .seconds(1))
        print("after escape visible=\(panel.isVisible) island open=\(model.isOpen)")
        type(.escape, into: controller.window)
        try await Task.sleep(for: .seconds(0.5))
        print("after second escape island open=\(model.isOpen)")

        // The island opened by itself, and the pointer goes over to the preview.
        controller.closesOnOutsideClick = true
        model.preferences.hoverAction = .open
        let frame = controller.window.frame
        controller.simulatedPointer = CGPoint(x: frame.midX, y: frame.maxY - 4)
        try await Task.sleep(for: .seconds(1.5))
        print("opened by the pointer=\(model.isOpen) wants keyboard=\(model.wantsKeyboard)")
        model.shelf.preview(model.shelf.files[0])
        try await Task.sleep(for: .seconds(1))
        controller.simulatedPointer = SnapshotScene.away
        panel.makeKey()
        try await Task.sleep(for: .seconds(2))
        print("pointer away visible=\(panel.isVisible) key=\(panel.isKeyWindow) island open=\(model.isOpen) closes on click=\(controller.closesOnClick)")
        _ = ShelfPreview.shared.close()
        try await Task.sleep(for: .seconds(2))
        print("preview gone island open=\(model.isOpen) closes on click=\(controller.closesOnClick)")
        model.close()
        model.shelf.removeAll()
        try await Task.sleep(for: .seconds(1))
        model.beginDrop()
        model.drop(MockData.files.map { .file($0) })
        for step in 1...10 {
            try await Task.sleep(for: .seconds(0.5))
            print("after the drop \(Double(step) / 2) s: \(model.phase)")
        }
    }

    /// Opens the lyrics, waits for the next line, scrolls away by a click on another one, and goes back.
    static func filmLyrics(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
        SnapshotScene.all.first { $0.name == "lyrics-home" }?.prepare(model)
        try await Task.sleep(for: .seconds(1.5))
        model.open(.lyrics)
        try await film("20-lyrics", camera, folder)
        model.music.seek(to: 16.7)
        try await film("21-line", camera, folder)
        model.music.seek(to: 53)
        try await film("22-jump", camera, folder)

        // Two fingers look around, and then a line down there is clicked.
        model.music.seek(to: 8.2)
        try await Task.sleep(for: .seconds(1.5))
        let window = controller.window, place = CGPoint(x: 200, y: window.frame.height - 300)
        try await scroll(CGSize(width: 0, height: -30), at: place, in: window)
        try await Task.sleep(for: .seconds(0.3))
        for kind in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            NSEvent.mouseEvent(
                with: kind, location: place, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            ).map(window.sendEvent)
        }
        try await film("22-click", camera, folder)
        print("clicked, plays from \(model.music.progress?.position(at: .now) ?? -1)")

        // Without the camera, which costs more than the movement itself.
        try await Task.sleep(for: .seconds(1.5))
        for name in ["rest", "jumps"] {
            let pulse = Pulse()
            for position in [57.0, 8.2, 36.2, 12.1] {
                if name == "jumps" { model.music.seek(to: position) }
                try await Task.sleep(for: .seconds(0.9))
            }
            print("lyrics \(name): \(pulse.stop())")
        }
        model.open(.home)
        try await film("23-lyrics-back", camera, folder)
    }

    /// `-live YES -seek YES` jumps twice in the real song, right after each other, and goes back. Silent while it is paused. The bar must never return to an old place.
    static func trySeek(_ model: IslandModel) async throws {
        let music = model.music
        music.start()
        for _ in 0..<40 where music.progress == nil { try await Task.sleep(for: .seconds(0.1)) }
        guard let player = music.state?.player, let start = music.progress?.position(at: .now) else { return print("seek: nothing plays") }
        let isPlaying = music.state?.isPlaying == true, began = Date.now, target = start < 100 ? start + 60 : start - 60
        music.seek(to: target - 20)
        try await Task.sleep(for: .seconds(0.02))
        music.seek(to: target)
        var worst = 0.0, sought = Date.now
        for _ in 0..<40 {
            try await Task.sleep(for: .seconds(0.1))
            guard let shown = music.progress?.position(at: .now) else { continue }
            worst = max(worst, abs(shown - target - (isPlaying ? Date.now.timeIntervalSince(sought) : 0)))
        }
        let heard = await PlayerRemote.position(of: player) ?? -1, shown = music.progress?.position(at: .now) ?? -1
        print("seek \(isPlaying ? "playing" : "paused"): from \(String(format: "%.1f", start)) to \(String(format: "%.1f", target)), the player is at \(String(format: "%.1f", heard)). The bar was never more than \(String(format: "%.2f", worst)) s off, at the end it is \(String(format: "%.2f", shown - heard)) s ahead of the player")
        sought = .now
        music.seek(to: start + (isPlaying ? sought.timeIntervalSince(began) : 0))
        try await Task.sleep(for: .seconds(1))
    }

    /// Counts the frames of the display that the main thread missed, and what it worked meanwhile.
    final class Pulse: NSObject {
        private var link: CADisplayLink?
        private var last = CACurrentMediaTime()
        private var frames = 0, missed = 0, longest = 0.0, first: Double?
        private let start = CACurrentMediaTime(), work = processorTime()

        override init() {
            super.init()
            link = NSScreen.screens.first?.displayLink(target: self, selector: #selector(beat))
            link?.add(to: .main, forMode: .common)
        }

        @objc private func beat(_ link: CADisplayLink) {
            let now = CACurrentMediaTime()
            // The first one says how long a click takes to be seen.
            if first == nil {
                first = now - last
            } else {
                longest = max(longest, now - last)
                missed += max(Int(((now - last) / link.duration).rounded()) - 1, 0)
            }
            last = now
            frames += 1
        }

        func stop() -> String {
            link?.invalidate()
            let load = (processorTime() - work) / (CACurrentMediaTime() - start) * 100
            return "begins after \(Int((first ?? 0) * 1000)) ms, \(frames) frames, \(missed) missed, longest wait \(Int(longest * 1000)) ms, \(String(format: "%.1f", load)) % of a core"
        }
    }

    /// `-motion YES` opens, turns pages and closes again and again, without the camera. `-part open` does only one of it.
    static func weighMotion(_ model: IslandModel) async throws {
        MockData.play(on: model)
        model.timer.start(minutes: 25)
        let only = UserDefaults.standard.string(forKey: "part")
        let parts: [(String, [IslandScreen?])] = [
            ("open", [.home, nil]), ("pages", [.home, .timer, .calendar, .shelf]), ("controls", [.controls, nil]), ("lyrics", [.home, .lyrics]), ("calendar", [.timer, .calendar])
        ]
        for (name, screens) in parts where only == nil || only == name {
            model.close()
            try await Task.sleep(for: .seconds(1.2))
            for step in 0..<8 {
                let screen = screens[step % screens.count], pulse = Pulse()
                if let screen { model.open(screen) } else { model.close() }
                try await Task.sleep(for: .seconds(0.8))
                print("motion \(name) \(step) \(screen?.title ?? "closed"): \(pulse.stop())")
            }
        }
    }

    /// Of this process so far, in seconds.
    static func processorTime() -> Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        return Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1_000_000
    }

    /// The bars dance, settle for a pause and dance again.
    static func filmWaves(_ model: IslandModel, _ camera: Camera, _ folder: URL) async throws {
        var song = MockData.song
        for (index, isPlaying) in [true, false, true].enumerated() {
            song.isPlaying = isPlaying
            model.music.show(song, image: MockData.covers[0])
            model.open(.home)
            if index == 0 { try await Task.sleep(for: .seconds(1)) }
            try await film("24-waves-\(index)", camera, folder, height: 200, every: 2)
        }
    }

    /// The month opens and closes, a line follows another one, and a lock opens before the music comes back.
    static func filmNews(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
        model.close()
        try await Task.sleep(for: .seconds(1))
        SnapshotScene.all.first { $0.name == "calendar" }?.prepare(model)
        try await Task.sleep(for: .seconds(1.2))
        for key in [SnapshotScene.Key.tab, .space] { type(key, into: controller.window) }
        try await film("30-month", camera, folder, height: 960, every: 2)
        type(.space, into: controller.window)
        try await film("31-month-away", camera, folder, height: 960, every: 2)
        SnapshotScene.all.first { $0.name == "lyrics-turn" }?.prepare(model)
        try await Task.sleep(for: .seconds(0.7))
        model.music.seek(to: 21.6)
        try await film("32-line", camera, folder)
        model.close()
        try await Task.sleep(for: .seconds(0.8))
        model.screenDidLock()
        try await Task.sleep(for: .seconds(0.6))
        model.screenDidUnlock()
        try await film("33-unlock", camera, folder, height: 120, seconds: 2.2)
        model.notify(MockData.disk.connected, for: 5)
        try await film("34-disk", camera, folder, height: 200)
    }
}

/// The clipboard as it stands on the open island.
private struct OpenPage: View {
    var model: IslandModel

    var body: some View {
        ClipboardScreen(model: model)
            .readableOnGlass()
            .frame(width: 420)
    }
}
#endif
