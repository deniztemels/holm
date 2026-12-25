#if DEBUG
import IslandCore
import Quartz
import ScreenCaptureKit
import SwiftUI

/// Films the real panel over test backdrops when launched with `-snapshots <folder>`.
/// Every scene becomes one sheet with all backdrops. `-only idle,peek` limits the scenes, `-backdrops light` the backdrops, `-film YES` adds motion.
/// Only windows of this process are captured, which needs no screen recording permission.
enum SnapshotRenderer {
    static var outputFolder: URL? {
        UserDefaults.standard.string(forKey: "snapshots").map { URL(filePath: $0) }
    }

    static func run(in folder: URL) async {
        // A separate suite, so pictures never touch the user's own timer.
        let defaults = UserDefaults(suiteName: "com.deniztemel.Lately.snapshots") ?? .standard
        defaults.removePersistentDomain(forName: "com.deniztemel.Lately.snapshots")
        // `-live YES` reads the real volume, battery and load. Reading needs no permission.
        let isLive = UserDefaults.standard.bool(forKey: "live")
        let model = IslandModel(
            timer: TimerStore(defaults: defaults), calendar: CalendarStore(isLive: false, defaults: defaults), reminders: ReminderStore(isLive: false), shelf: ShelfStore(board: NSPasteboard(name: .init("com.deniztemel.Lately.snapshots.copies"))), agents: AgentStore(folder: folder.appending(path: "agents")),
            audio: AudioStore(isLive: isLive || UserDefaults.standard.bool(forKey: "sleep")), microphone: MicrophoneStore(isLive: false), brightness: BrightnessStore(isLive: isLive), awake: AwakeStore(isLive: isLive), system: SystemStore(isLive: isLive),
            music: MusicStore(isLive: isLive), lyrics: LyricsStore(isLive: false), preferences: Preferences(defaults: defaults),
            shortcut: ShortcutStore(defaults: defaults, isLive: isLive), clipboard: ClipboardStore(pins: nil),
            downloads: DownloadStore(folder: UserDefaults.standard.string(forKey: "downloads").map { URL(filePath: $0) } ?? folder),
            disks: DiskStore(isLive: false), connection: ConnectionStore(isLive: false), locks: LockStore(isLive: false)
        )
        let controller = IslandController(model: model)
        controller.closesOnOutsideClick = false
        controller.simulatedPointer = SnapshotScene.away
        let window = makeBackdropWindow()
        // `-bare YES` shows the island over the real screen, because the backdrop costs something as well.
        if !UserDefaults.standard.bool(forKey: "bare") { window.orderFrontRegardless() }
        controller.show()
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try await Task.sleep(for: .seconds(0.6))
            let camera = try await makeCamera()
            var sheets: [String: [CGImage]] = [:]
            let only = UserDefaults.standard.string(forKey: "only")?.split(separator: ",").map(String.init)
            let scenes = SnapshotScene.all.filter { only?.contains($0.name) ?? true }
            let backdrops = UserDefaults.standard.string(forKey: "backdrops")?.split(separator: ",").map(String.init)
            for backdrop in SnapshotBackdrop.allCases where backdrops?.contains(backdrop.rawValue) ?? SnapshotBackdrop.forTests.contains(backdrop) {
                window.contentView = NSHostingView(rootView: SnapshotBackdropView(backdrop: backdrop))
                window.appearance = backdrop.appearance
                // Glass takes a moment to follow a new appearance.
                try await Task.sleep(for: .seconds(2))
                model.timer.stop()
                for scene in scenes {
                    controller.simulatedPointer = SnapshotScene.away
                    if !isLive { model.music.show(nil) }
                    model.calendar.show([], access: .notAsked)
                    model.reminders.show([], access: .denied)
                    model.shortcut.show(nil)
                    if model.isOpen {
                        // Nobody closes and opens the island in the same moment.
                        model.close()
                        try await Task.sleep(for: .seconds(0.2))
                    }
                    scene.prepare(model)
                    if case .peek = scene.state {
                        // The real path: the pointer rests on the closed island.
                        let frame = controller.window.frame
                        controller.simulatedPointer = CGPoint(x: frame.midX, y: frame.maxY - 4)
                    }
                    if !scene.droppedFiles.isEmpty {
                        try await Task.sleep(for: .seconds(0.4))
                        print("drop accepted:", drop(scene.droppedFiles as [NSURL], on: controller.window))
                    }
                    for key in scene.keys {
                        try await Task.sleep(for: .seconds(0.4))
                        type(key, into: controller.window)
                    }
                    try await Task.sleep(for: .seconds(scene.rest))
                    sheets[scene.name, default: []].append(try await capture(camera))
                    print("\(backdrop) \(scene.name) key=\(NSApp.keyWindow == controller.window) phase=\(model.phase)")
                    try await weigh(scene.name, controller)
                }
            }
            for (name, images) in sheets { try write(sheet(of: images), name, folder) }
            // `-hold 40` keeps the last scene on screen, to measure what it costs.
            try await Task.sleep(for: .seconds(UserDefaults.standard.double(forKey: "hold")))
            if UserDefaults.standard.bool(forKey: "settings") { try await photographSettings(model, folder) }
            if UserDefaults.standard.bool(forKey: "touch") { try await tryGestures(model, controller, camera, folder) }
            if UserDefaults.standard.bool(forKey: "menu") { describe(IslandMenu(model: model).makeMenu()) }
            if UserDefaults.standard.string(forKey: "downloads") != nil { try await followDownloads(model, camera, folder) }
            if UserDefaults.standard.bool(forKey: "sleep") { try await trySleepTimer(model) }
            if UserDefaults.standard.bool(forKey: "countdown") { try await tryCountdown(model, controller, camera, defaults, folder) }
            if UserDefaults.standard.integer(forKey: "stress") > 0 { try await stress(model, rounds: UserDefaults.standard.integer(forKey: "stress")) }
            if UserDefaults.standard.bool(forKey: "text") { try await tryText(model, controller, camera, folder) }
            if UserDefaults.standard.bool(forKey: "entry") { try await tryEntry(model, controller, camera, folder) }
            if UserDefaults.standard.bool(forKey: "preview") { try await tryPreview(model, controller) }
            if UserDefaults.standard.string(forKey: "film") == "lyrics" { try await filmLyrics(model, camera, folder) }
            if UserDefaults.standard.string(forKey: "film") == "waves" { try await filmWaves(model, camera, folder) }
            if UserDefaults.standard.string(forKey: "film") == "news" { try await filmNews(model, controller, camera, folder) }
            if UserDefaults.standard.bool(forKey: "film") {
                model.timer.stop()
                MockData.film.prepare(model)
                MockData.play(on: model)
                try await Task.sleep(for: .seconds(1))
                let frame = controller.window.frame
                controller.simulatedPointer = CGPoint(x: frame.midX, y: frame.maxY - 4)
                try await film("1-peek", camera, folder)
                model.open()
                try await film("2-open", camera, folder)
                model.music.show(MockData.nextSong, image: MockData.covers[1])
                try await film("3-next", camera, folder)
                swipe(by: -12, in: controller.window)
                try await film("5-page", camera, folder)
                print("swiped to \(model.page)")
                swipe(by: 12, in: controller.window)
                try await film("6-page-back", camera, folder)
                print("swiped back to \(model.page)")
                controller.simulatedPointer = SnapshotScene.away
                model.close()
                try await film("4-close", camera, folder)
                model.timer.start(minutes: 25)
                try await film("7-split", camera, folder)
                let bubble = IslandLayout.bubbleCenter(width: model.layout.width, split: 1)
                controller.simulatedPointer = CGPoint(x: frame.midX + bubble, y: frame.maxY - 6)
                try await Task.sleep(for: .seconds(1))
                print("bubble shows \(model.focus?.kind as Any) in \(model.phase)")
                controller.simulatedPointer = SnapshotScene.away
                try await Task.sleep(for: .seconds(1))
                model.openSecond()
                try await film("11-bubble-open", camera, folder)
                model.close()
                try await film("12-bubble-close", camera, folder)
                controller.simulatedPointer = SnapshotScene.away
                model.close()
                model.timer.stop()
                model.open(.timer)
                try await Task.sleep(for: .seconds(1))
                model.timer.start(.classic)
                try await film("8-start", camera, folder)
                model.timer.pause()
                try await film("9-pause", camera, folder)
                model.timer.show(CountdownTimer(minutes: 25, startingAt: .now - 1499), Pomodoro(plan: .classic))
                try await Task.sleep(for: .seconds(0.8))
                try await film("13-over-open", camera, folder)
                model.close()
                model.music.show(nil)
                model.timer.show(CountdownTimer(minutes: 25, startingAt: .now - 1499), Pomodoro(plan: .classic))
                try await Task.sleep(for: .seconds(0.8))
                try await film("10-over", camera, folder)
                model.timer.stop()
                MockData.fillControls(on: model)
                model.open(.shelf)
                try await Task.sleep(for: .seconds(1))
                model.open(.controls)
                try await film("14-controls", camera, folder)
                model.close()
                MockData.play(on: model)
                model.timer.start(minutes: 25)
                try await Task.sleep(for: .seconds(1))
                controller.simulatedPointer = CGPoint(x: frame.midX, y: frame.maxY - 4)
                try await film("15-two-peek", camera, folder)
                controller.simulatedPointer = SnapshotScene.away
                try await film("16-two-leave", camera, folder)
                try await Task.sleep(for: .seconds(0.5))
                model.open()
                try await film("17-two-open", camera, folder)
                model.close()
                try await film("18-two-close", camera, folder)
                model.timer.stop()
                try await film("19-one-again", camera, folder)
            }
        } catch {
            print("Snapshot failed: \(error)")
        }
        NSApp.terminate(nil)
    }

    private static func photographSettings(_ model: IslandModel, _ folder: URL) async throws {
        let settings = SettingsWindow(model: model)
        settings.show()
        guard let window = settings.window else { return }
        for name in [NSAppearance.Name.darkAqua, .aqua] {
            window.appearance = NSAppearance(named: name)
            try await Task.sleep(for: .seconds(1.5))
            let content = try await SCShareableContent.currentProcess
            guard let target = content.windows.first(where: { $0.windowID == CGWindowID(window.windowNumber) }) else { return }
            let configuration = SCStreamConfiguration()
            configuration.width = Int(target.frame.width) * 2
            configuration.height = Int(target.frame.height) * 2
            let image = try await SCScreenshotManager.captureImage(
                contentFilter: SCContentFilter(desktopIndependentWindow: target), configuration: configuration
            )
            try write(image, "settings-\(name == .aqua ? "light" : "dark")", folder)
        }
        for item in NSApp.mainMenu?.items ?? [] {
            print("menu:", item.submenu?.items.map { "\($0.title) \($0.keyEquivalent)" } ?? [])
        }
        print("settings key=\(window.isKeyWindow) shortcut=\(model.shortcut.isActive)")
        window.close()
    }

    private static func drop(_ objects: [any NSPasteboardWriting], on window: NSWindow) -> Bool {
        let board = NSPasteboard(name: .init("com.deniztemel.Lately.snapshots"))
        board.clearContents()
        board.writeObjects(objects)
        let info = SnapshotDrag(pasteboard: board, window: window)
        guard let view = window.contentView, view.draggingEntered(info) == .copy else { return false }
        return view.performDragOperation(info)
    }

    /// Goes straight to the panel of this process, so it needs no Accessibility permission.
    private static func type(_ key: SnapshotScene.Key, into window: NSWindow) {
        press(key.characters, code: key.rawValue, into: window)
    }

    private static func press(_ characters: String, code: UInt16, into window: NSWindow) {
        for kind in [NSEvent.EventType.keyDown, .keyUp] {
            NSEvent.keyEvent(
                with: kind, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, characters: characters,
                charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code
            ).map(window.sendEvent)
        }
    }

    /// `-touch YES` scrolls a full day and reorders the Now page with real events.
    private static func tryGestures(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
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
    }

    private static func firstScrollView(in view: NSView) -> NSScrollView? {
        view as? NSScrollView ?? view.subviews.lazy.compactMap(firstScrollView).first
    }

    /// Five steps of two fingers on the trackpad.
    private static func swipe(by step: Double, in window: NSWindow) {
        let phases: [NSEvent.Phase] = [.began, .changed, .changed, .changed, .changed, .ended]
        for phase in phases {
            guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0, wheel2: 0, wheel3: 0) else { return }
            event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
            event.setIntegerValueField(.scrollWheelEventScrollPhase, value: Int64(phase == .began ? 1 : phase == .changed ? 2 : 4))
            event.setDoubleValueField(.scrollWheelEventPointDeltaAxis2, value: phase == .ended ? 0 : step)
            if let event = NSEvent(cgEvent: event) { window.sendEvent(event) }
        }
    }

    private typealias Camera = (filter: SCContentFilter, configuration: SCStreamConfiguration)

    private static func makeCamera() async throws -> Camera {
        let content = try await SCShareableContent.currentProcess
        guard let display = content.displays.first else { throw CocoaError(.featureUnsupported) }
        let size = IslandLayout.panelSize
        let configuration = SCStreamConfiguration()
        configuration.sourceRect = CGRect(
            x: Double(display.width) / 2 - size.width / 2, y: 0, width: size.width, height: size.height
        )
        configuration.width = Int(size.width) * 2
        configuration.height = Int(size.height) * 2
        configuration.showsCursor = false
        return (SCContentFilter(display: display, including: content.windows), configuration)
    }

    private static func capture(_ camera: Camera) async throws -> CGImage {
        try await SCScreenshotManager.captureImage(contentFilter: camera.filter, configuration: camera.configuration)
    }

    /// `-menu YES` says what the right-click menu of the last scene holds.
    private static func describe(_ menu: NSMenu, indent: String = "menu ") {
        for item in menu.items {
            print(indent + (item.isSeparatorItem ? "---" : "\(item.state == .on ? "✓ " : "")\(item.title)"))
            item.submenu.map { describe($0, indent: indent + "    ") }
        }
    }

    /// `-downloads <folder>` takes a picture whenever the island changes, while a browser puts something there.
    private static func followDownloads(_ model: IslandModel, _ camera: Camera, _ folder: URL) async throws {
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
    private static func trySleepTimer(_ model: IslandModel) async throws {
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

    /// `-countdown YES` moves the pointer over events and uses the menu of a right click there.
    private static func tryCountdown(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ defaults: UserDefaults, _ folder: URL) async throws {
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
    private static func weigh(_ name: String, _ controller: IslandController) async throws {
        let seconds = UserDefaults.standard.double(forKey: "cost")
        guard seconds > 0 else { return }
        func processorTime() -> Double {
            var usage = rusage()
            getrusage(RUSAGE_SELF, &usage)
            return Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1_000_000
        }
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
    private static func stress(_ model: IslandModel, rounds: Int) async throws {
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
    private static func tryText(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
        let board = NSPasteboard(name: .init("com.deniztemel.Lately.snapshots.copies"))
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
    private static func tryEntry(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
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
    private static func tryPreview(_ model: IslandModel, _ controller: IslandController) async throws {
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
    private static func filmLyrics(_ model: IslandModel, _ camera: Camera, _ folder: URL) async throws {
        SnapshotScene.all.first { $0.name == "lyrics-home" }?.prepare(model)
        try await Task.sleep(for: .seconds(1.5))
        model.open(.lyrics)
        try await film("20-lyrics", camera, folder)
        model.music.seek(to: 16.7)
        try await film("21-line", camera, folder)
        model.music.seek(to: 53)
        try await film("22-jump", camera, folder)
        model.open(.home)
        try await film("23-lyrics-back", camera, folder)
    }

    /// The bars dance, settle for a pause and dance again.
    private static func filmWaves(_ model: IslandModel, _ camera: Camera, _ folder: URL) async throws {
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
    private static func filmNews(_ model: IslandModel, _ controller: IslandController, _ camera: Camera, _ folder: URL) async throws {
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

    private static func film(_ name: String, _ camera: Camera, _ folder: URL, height: Int = 560, seconds: Double = 0.9, every step: Int = 3) async throws {
        let start = ContinuousClock.now
        var frames: [(CGImage, Int)] = []
        while start.duration(to: .now) < .seconds(seconds) {
            let picture = try await capture(camera)
            // Nothing happens below that.
            let top = picture.cropping(to: CGRect(x: 0, y: 0, width: picture.width, height: height)) ?? picture
            frames.append((top, Int(start.duration(to: .now) / .milliseconds(1))))
        }
        // Not every frame is needed to judge a movement.
        let chosen = frames.enumerated().filter { $0.offset % step == 0 }.map(\.element)
        print("film", name, chosen.map(\.1))
        try write(sheet(of: chosen.map(\.0)), "film-\(name)", folder)
    }

    /// Two columns, in the order of `SnapshotBackdrop.allCases`.
    private static func sheet(of images: [CGImage]) throws -> CGImage {
        guard let first = images.first else { throw CocoaError(.featureUnsupported) }
        let rows = (images.count + 1) / 2
        guard let context = CGContext(
            data: nil, width: first.width * 2, height: first.height * rows, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw CocoaError(.featureUnsupported) }
        for (index, image) in images.enumerated() {
            let origin = CGPoint(x: index % 2 * first.width, y: (rows - 1 - index / 2) * first.height)
            context.draw(image, in: CGRect(origin: origin, size: CGSize(width: first.width, height: first.height)))
        }
        guard let result = context.makeImage() else { throw CocoaError(.featureUnsupported) }
        return result
    }

    private static func write(_ image: CGImage, _ name: String, _ folder: URL) throws {
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
            .write(to: folder.appending(path: "\(name).png"))
    }

    private static func makeBackdropWindow() -> NSWindow {
        let size = CGSize(width: 800, height: 800)
        let screen = NSScreen.screens.first?.frame ?? .zero
        let frame = CGRect(x: screen.midX - size.width / 2, y: screen.maxY - size.height, width: size.width, height: size.height)
        let window = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.level = .statusBar
        window.hidesOnDeactivate = false
        window.ignoresMouseEvents = true
        window.setFrame(frame, display: true)
        return window
    }
}
#endif
