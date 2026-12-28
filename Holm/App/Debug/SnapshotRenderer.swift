#if DEBUG
import IslandCore
import Quartz
import ScreenCaptureKit
import SwiftUI

/// Films the real panel over test backdrops when launched with `-snapshots <folder>`.
/// Every scene becomes one sheet with all backdrops. `-only idle,peek` limits the scenes, `-backdrops light` the backdrops, `-film YES` adds motion.
/// Only windows of this process are captured, which needs no screen recording permission.
/// Everything happens below the picture of the desktop, where it disturbs nobody. `-seen YES` brings it to the front.
enum SnapshotRenderer {
    static var outputFolder: URL? {
        UserDefaults.standard.string(forKey: "snapshots").map { URL(filePath: $0) }
    }

    /// Several runs at once would otherwise take the dropped files away from each other.
    static let ownName = "com.deniztemel.Lately.snapshots.\(ProcessInfo.processInfo.processIdentifier)"

    /// Stands in for the real clipboard.
    static let clipboardBoard = NSPasteboard(name: .init("\(ownName).clipboard"))

    static func run(in folder: URL) async {
        // A separate suite, so pictures never touch the user's own timer.
        let defaults = UserDefaults(suiteName: "com.deniztemel.Lately.snapshots") ?? .standard
        defaults.removePersistentDomain(forName: "com.deniztemel.Lately.snapshots")
        // `-live YES` reads the real volume, battery and load. Reading needs no permission.
        let isLive = UserDefaults.standard.bool(forKey: "live")
        let model = IslandModel(
            timer: TimerStore(defaults: defaults), stopwatch: StopwatchStore(defaults: defaults), calendar: CalendarStore(isLive: false, defaults: defaults), reminders: ReminderStore(isLive: false), shelf: ShelfStore(board: NSPasteboard(name: .init("\(ownName).copies")), file: nil), agents: AgentStore(folder: folder.appending(path: "agents")),
            audio: AudioStore(isLive: isLive || UserDefaults.standard.bool(forKey: "sleep")), microphone: MicrophoneStore(isLive: false), camera: CameraStore(isLive: isLive), brightness: BrightnessStore(isLive: isLive), awake: AwakeStore(isLive: isLive), system: SystemStore(isLive: isLive),
            music: MusicStore(isLive: isLive), lyrics: LyricsStore(isLive: false), preferences: Preferences(defaults: defaults),
            shortcut: ShortcutStore(defaults: defaults, isLive: isLive), clipboard: ClipboardStore(board: clipboardBoard, pins: nil),
            downloads: DownloadStore(folder: UserDefaults.standard.string(forKey: "downloads").map { URL(filePath: $0) } ?? folder),
            disks: DiskStore(isLive: false), connection: ConnectionStore(isLive: false), locks: LockStore(isLive: false), keySounds: KeySoundStore(defaults: defaults)
        )
        if UserDefaults.standard.bool(forKey: "clipboard") {
            await weighClipboard(model)
            return NSApp.terminate(nil)
        }
        let controller = IslandController(model: model)
        controller.closesOnOutsideClick = false
        controller.simulatedPointer = SnapshotScene.away
        let window = makeBackdropWindow()
        // `-bare YES` shows the island over the real screen, because the backdrop costs something as well.
        if !UserDefaults.standard.bool(forKey: "bare") { window.orderFrontRegardless() }
        if !UserDefaults.standard.bool(forKey: "seen") {
            let desktop = Int(CGWindowLevelForKey(.desktopWindow))
            window.level = NSWindow.Level(desktop - 21)
            controller.window.level = NSWindow.Level(desktop - 20)
        }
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
                // Never the real thing: macOS would ask the user.
                SoundLevels.shared.turn(DebugOptions.pretendsSound)
                for scene in scenes {
                    model.stopwatch.show(nil)
                    model.timer.stop()
                    controller.simulatedPointer = SnapshotScene.away
                    if !isLive { model.music.show(nil) }
                    model.calendar.show([], access: .notAsked)
                    model.calendar.prefersMonth(true)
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
            if UserDefaults.standard.bool(forKey: "ruler") { try await tryRuler(model, controller, camera, folder) }
            if UserDefaults.standard.bool(forKey: "keys") {
                print("keys:", await model.keySounds.measure(), "allowed:", CGPreflightListenEventAccess())
                var sounds = KeySoundSettings()
                sounds.isOn = true
                model.keySounds.show(sounds, isAllowed: false)
                try await photographSettings(model, folder)
            }
            if UserDefaults.standard.bool(forKey: "saved") { try await trySavedShelf(folder) }
            if UserDefaults.standard.string(forKey: "speech") != nil { try await trySpeech(model, camera, folder) }
            if UserDefaults.standard.bool(forKey: "bell") { try await tryBell(model, camera, folder) }
            if UserDefaults.standard.bool(forKey: "power") { try await tryPower(model, camera, folder) }
            if UserDefaults.standard.bool(forKey: "month") { try await tryMonth(model, controller, camera, folder) }
            if UserDefaults.standard.bool(forKey: "menu") { describe(IslandMenu(model: model).makeMenu()) }
            if UserDefaults.standard.string(forKey: "downloads") != nil { try await followDownloads(model, camera, folder) }
            if UserDefaults.standard.bool(forKey: "seek") { try await trySeek(model) }
            if UserDefaults.standard.bool(forKey: "sleep") { try await trySleepTimer(model) }
            if UserDefaults.standard.bool(forKey: "countdown") { try await tryCountdown(model, controller, camera, defaults, folder) }
            if UserDefaults.standard.bool(forKey: "lockscreen") { try await tryLockScreen(model, folder) }
            if UserDefaults.standard.integer(forKey: "stress") > 0 { try await stress(model, rounds: UserDefaults.standard.integer(forKey: "stress")) }
            if UserDefaults.standard.bool(forKey: "text") { try await tryText(model, controller, camera, folder) }
            if UserDefaults.standard.bool(forKey: "entry") { try await tryEntry(model, controller, camera, folder) }
            if UserDefaults.standard.bool(forKey: "preview") { try await tryPreview(model, controller) }
            if UserDefaults.standard.string(forKey: "film") == "lyrics" { try await filmLyrics(model, controller, camera, folder) }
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
                let bubble = IslandLayout.Bubble.center(model.layout.bubble, beside: model.layout.width, split: 1) + model.layout.shift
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
                model.timer.startPomodoro()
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

    static func photographSettings(_ model: IslandModel, _ folder: URL) async throws {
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
            // Page by page, because the window scrolls.
            let list = scrollView(in: window.contentView)
            let height = list?.documentView?.bounds.height ?? 0, page = (list?.contentView.bounds.height ?? 1) - 90
            for (index, top) in stride(from: 0, to: max(height - 90, 1), by: page).enumerated() {
                list?.contentView.scroll(to: CGPoint(x: 0, y: min(top, max(height - page - 90, 0))))
                try await Task.sleep(for: .seconds(0.4))
                let image = try await SCScreenshotManager.captureImage(
                    contentFilter: SCContentFilter(desktopIndependentWindow: target), configuration: configuration
                )
                try write(image, "settings-\(name == .aqua ? "light" : "dark")-\(index)", folder)
            }
        }
        for item in NSApp.mainMenu?.items ?? [] {
            print("menu:", item.submenu?.items.map { "\($0.title) \($0.keyEquivalent)" } ?? [])
        }
        print("settings key=\(window.isKeyWindow) shortcut=\(model.shortcut.isActive)")
        window.close()
    }

    private static func scrollView(in view: NSView?) -> NSScrollView? {
        guard let view else { return nil }
        if let list = view as? NSScrollView { return list }
        return view.subviews.lazy.compactMap { scrollView(in: $0) }.first
    }

    static func drop(_ objects: [any NSPasteboardWriting], on window: NSWindow) -> Bool {
        let board = NSPasteboard(name: .init(ownName))
        board.clearContents()
        board.writeObjects(objects)
        let info = SnapshotDrag(pasteboard: board, window: window)
        guard let view = window.contentView, view.draggingEntered(info) == .copy else { return false }
        return view.performDragOperation(info)
    }

    /// Goes straight to the panel of this process, so it needs no Accessibility permission.
    static func type(_ key: SnapshotScene.Key, into window: NSWindow) {
        press(key.characters, code: key.rawValue, into: window)
    }

    static func press(_ characters: String, code: UInt16, into window: NSWindow) {
        for kind in [NSEvent.EventType.keyDown, .keyUp] {
            NSEvent.keyEvent(
                with: kind, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, characters: characters,
                charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code
            ).map(window.sendEvent)
        }
    }

    /// Five steps of two fingers on the trackpad.
    static func swipe(by step: Double, in window: NSWindow) {
        let phases: [NSEvent.Phase] = [.began, .changed, .changed, .changed, .changed, .ended]
        for phase in phases {
            guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0, wheel2: 0, wheel3: 0) else { return }
            event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
            event.setIntegerValueField(.scrollWheelEventScrollPhase, value: Int64(phase == .began ? 1 : phase == .changed ? 2 : 4))
            event.setDoubleValueField(.scrollWheelEventPointDeltaAxis2, value: phase == .ended ? 0 : step)
            if let event = NSEvent(cgEvent: event) { window.sendEvent(event) }
        }
    }

    /// `-menu YES` says what the right-click menu of the last scene holds.
    static func describe(_ menu: NSMenu, indent: String = "menu ") {
        for item in menu.items {
            print(indent + (item.isSeparatorItem ? "---" : "\(item.state == .on ? "✓ " : "")\(item.title)"))
            item.submenu.map { describe($0, indent: indent + "    ") }
        }
    }
}
#endif
