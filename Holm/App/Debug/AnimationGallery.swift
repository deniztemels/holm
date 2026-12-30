#if DEBUG
import IslandCore
import SwiftUI

/// Plays every animation of the island in a window of its own, with made-up data and the timing of the real thing.
/// Runs instead of the island when the bundle identifier ends in `.gallery`, so it never meets the Holm that is in use.
@Observable
final class AnimationGallery {
    static var isWanted: Bool { Bundle.main.bundleIdentifier?.hasSuffix(".gallery") == true }

    private(set) var model = AnimationGallery.makeModel()
    private(set) var current = GalleryAnimation.all[0]
    /// Every showing begins with a new island, because some things are only announced once in ten minutes.
    private(set) var round = 0
    private(set) var isPlaying = false
    private(set) var playsAll = false
    var repeats = false
    var backdrop = SnapshotBackdrop.poster
    @ObservationIgnored private var run: Task<Void, Never>?
    @ObservationIgnored private var window: NSWindow?

    func show() {
        NSApp.setActivationPolicy(.regular)
        let window = makeWindow()
        window.center()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        play(current)
    }

    func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: GalleryView(gallery: self)))
        window.title = "Holm Animations"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) { _ in
            MainActor.assumeIsolated { NSApp.terminate(nil) }
        }
        self.window = window
        return window
    }

    func play(_ animation: GalleryAnimation) {
        playsAll = false
        start(animation)
    }

    func playAll() {
        guard !playsAll else { return stop() }
        playsAll = true
        start(GalleryAnimation.all[0])
    }

    func step(by distance: Int) {
        let all = GalleryAnimation.all, index = all.firstIndex { $0.name == current.name } ?? 0
        play(all[(index + distance + all.count) % all.count])
    }

    private func stop() {
        run?.cancel()
        playsAll = false
        isPlaying = false
    }

    private func start(_ animation: GalleryAnimation) {
        run?.cancel()
        current = animation
        let model = Self.makeModel()
        model.motion.screen = window?.screen
        self.model = model
        round += 1
        isPlaying = true
        run = Task {
            do {
                // The empty island is there first, and the eye finds it.
                try await Task.sleep(for: .seconds(0.7))
                try await animation.play(model)
                try await Task.sleep(for: .seconds(0.8))
                isPlaying = false
                if playsAll {
                    let all = GalleryAnimation.all, next = (all.firstIndex { $0.name == animation.name } ?? 0) + 1
                    if all.indices.contains(next) { start(all[next]) } else { playsAll = false }
                } else if repeats {
                    start(animation)
                }
            } catch {}
        }
    }

    /// Nothing in it reads or changes the Mac.
    static func makeModel() -> IslandModel {
        let name = "com.deniztemel.Lately.gallery.samples"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        let folder = URL.temporaryDirectory.appending(path: "holm-gallery", directoryHint: .isDirectory)
        let model = IslandModel(
            timer: TimerStore(defaults: defaults), stopwatch: StopwatchStore(defaults: defaults), calendar: CalendarStore(isLive: false, defaults: defaults),
            reminders: ReminderStore(isLive: false), shelf: ShelfStore(board: NSPasteboard(name: .init("\(name).copies")), file: nil),
            agents: AgentStore(folder: folder.appending(path: "agents")), audio: AudioStore(isLive: false), microphone: MicrophoneStore(isLive: false),
            camera: CameraStore(isLive: false), brightness: BrightnessStore(isLive: false), awake: AwakeStore(isLive: false), system: SystemStore(isLive: false),
            music: MusicStore(isLive: false), lyrics: LyricsStore(isLive: false), preferences: Preferences(defaults: defaults),
            shortcut: ShortcutStore(defaults: defaults, isLive: false), clipboard: ClipboardStore(board: NSPasteboard(name: .init("\(name).clipboard")), pins: nil),
            screenshots: ScreenshotStore(folder: folder), downloads: DownloadStore(folder: folder), disks: DiskStore(isLive: false),
            connection: ConnectionStore(isLive: false), locks: LockStore(isLive: false), apps: AppWatch(isLive: false)
        )
        model.notch = DebugOptions.simulatedNotch
        return model
    }
}

struct GalleryAnimation {
    enum Group: String, CaseIterable {
        case battery = "Battery", clocks = "Timer", devices = "Devices", levels = "Sound and light", notices = "Notices", music = "Music", island = "The island itself"
    }

    var name: String
    var note: String
    var group: Group
    /// Returns once everything has come to rest.
    var play: @MainActor (IslandModel) async throws -> Void

    private static func wait(_ seconds: Double) async throws { try await Task.sleep(for: .seconds(seconds)) }

    /// What the island makes of a change of the battery.
    private static func power(_ model: IslandModel, from old: BatteryState, to new: BatteryState) {
        var watch = PowerWatch()
        _ = watch.notice(for: old)
        if let notice = watch.notice(for: new) { model.system.onNotice?(notice) }
        model.publish(new.activities, from: "system")
    }

    private static func publish(_ activities: [Activity], on model: IslandModel) { model.publish(activities, from: "gallery") }

    private static func change(_ levels: [Double], _ show: (Double) -> Void) async throws {
        for level in levels {
            show(level)
            try await wait(0.16)
        }
        try await wait(1.6)
    }

    static let all: [GalleryAnimation] = [
        // MARK: Battery
        .init(name: "Plugged in", note: "The charger is connected at 68%.", group: .battery) { model in
            power(model, from: .init(level: 0.68, isPluggedIn: false), to: .init(level: 0.68, isPluggedIn: true, isCharging: true))
            try await wait(3.4)
        },
        .init(name: "Plugged in, nearly empty", note: "The same at 12%.", group: .battery) { model in
            power(model, from: .init(level: 0.12, isPluggedIn: false), to: .init(level: 0.12, isPluggedIn: true, isCharging: true))
            try await wait(3.4)
        },
        .init(name: "Fully charged", note: "The battery reaches 100% on the charger.", group: .battery) { model in
            power(model, from: .init(level: 0.99, isPluggedIn: true), to: .init(level: 1, isPluggedIn: true))
            try await wait(3.4)
        },
        .init(name: "Low battery", note: "20% on the way down, said once.", group: .battery) { model in
            power(model, from: .init(level: 0.21, isPluggedIn: false), to: .init(level: 0.2, isPluggedIn: false, minutesLeft: 40))
            try await wait(5.4)
        },
        .init(name: "Critical battery", note: "10%. It stays in the closed island afterwards.", group: .battery) { model in
            power(model, from: .init(level: 0.11, isPluggedIn: false), to: .init(level: 0.1, isPluggedIn: false))
            try await wait(6)
        },

        // MARK: Timer
        .init(name: "Timer starts", note: "25 minutes begin, with a glow at the edge.", group: .clocks) { model in
            model.timer.start(minutes: 25)
            try await wait(3)
        },
        .init(name: "Timer ends", note: "The bell rings, and goes on in the closed island.", group: .clocks) { model in
            model.timer.show(CountdownTimer(minutes: 25, startingAt: .now - 1499))
            try await wait(12)
        },
        .init(name: "Focus ends", note: "A steaming cup, because a break comes next.", group: .clocks) { model in
            model.timer.show(CountdownTimer(minutes: 25, startingAt: .now - 1499), Pomodoro(plan: .classic))
            try await wait(12)
        },
        .init(name: "Stay in a few apps", note: "Chosen on the timer page, then brought back.", group: .clocks) { model in
            let app = Stay.App(id: "sample", name: "ChatGPT"), other = Stay.App(id: "other", name: "Claude")
            model.apps.sampleOpen = [app, other] + ["Safari", "Notes", "Spotify", "Mail"].map { Stay.App(id: $0, name: $0) }
            model.timer.mode = .stay
            model.open(.timer)
            try await wait(1.6)
            model.preferences.stayApps = [app]
            try await wait(0.8)
            model.preferences.stayApps = [app, other]
            try await wait(1.2)
            model.timer.start(in: [app, other])
            try await wait(2)
            model.offerLeaving()
            try await wait(3)
            model.leaveStay()
            try await wait(1.6)
        },
        .init(name: "Pause and resume", note: "The ring of the closed timer.", group: .clocks) { model in
            model.timer.show(MockData.countdown(25, left: 1072))
            try await wait(1.6)
            model.timer.pause()
            try await wait(1.6)
            model.timer.resume()
            try await wait(1.6)
        },
        .init(name: "Stopwatch", note: "It starts and counts in the closed island.", group: .clocks) { model in
            model.stopwatch.toggle()
            try await wait(4)
        },

        // MARK: Devices
        .init(name: "Headphones", note: "Their battery arrives a moment later.", group: .devices) { model in
            var notice = Activity(id: "output-1", kind: .outputConnected, title: "AirPods Pro", symbol: "airpods.pro")
            model.audio.onNotice?(notice)
            try await wait(0.8)
            notice.badge = "52%"
            notice.progress = 0.52
            model.audio.onNoticeUpdate?(notice)
            try await wait(3)
        },
        .init(name: "Disk connected", note: "With a button to eject it.", group: .devices) { model in
            model.disks.onNotice?(MockData.disk.connected)
            try await wait(5.4)
        },
        .init(name: "Disk ejected", note: "First on its way, then safe to remove.", group: .devices) { model in
            model.disks.onNotice?(MockData.disk.ejecting)
            try await wait(1.2)
            model.disks.onNotice?(MockData.disk.ejected(true))
            try await wait(3)
        },
        .init(name: "Internet gone and back", note: "Two notices, one after the other.", group: .devices) { model in
            model.notify(Activity(id: "connection", kind: .connectionLost, title: "No internet"), for: HoverMachine.announcementDuration)
            try await wait(4.8)
            model.notify(Activity(id: "connection", kind: .connectionBack, title: "Back online"), for: HoverMachine.announcementDuration)
            try await wait(4.4)
        },
        .init(name: "Camera on", note: "A green light, then a symbol that stays.", group: .devices) { model in
            publish(MicrophoneUse.activities(for: [], isMuted: false, cameras: ["FaceTime HD Camera"]), on: model)
            model.shine(Glow(color: .islandCamera, strength: 0.35))
            try await wait(3)
        },
        .init(name: "Microphone on, then muted", note: "While an app listens.", group: .devices) { model in
            publish(MicrophoneUse.activities(for: ["Zoom"], isMuted: false), on: model)
            try await wait(2)
            publish(MicrophoneUse.activities(for: ["Zoom"], isMuted: true), on: model)
            try await wait(2)
        },

        // MARK: Sound and light
        .init(name: "Volume", note: "Up in steps, as with the keys.", group: .levels) { model in
            try await change([0.31, 0.375, 0.44, 0.5, 0.56, 0.625, 0.69]) { level in
                model.audio.show(MockData.outputs, volume: level)
                model.audio.onVolumeChange?()
            }
        },
        .init(name: "Muted", note: "Down to nothing and back.", group: .levels) { model in
            for level in [0.5, 0, 0.5] {
                model.audio.show(MockData.outputs, volume: level)
                model.audio.onVolumeChange?()
                try await wait(0.9)
            }
            try await wait(1)
        },
        .init(name: "Brightness", note: "From dark to bright.", group: .levels) { model in
            try await change([0.31, 0.375, 0.44, 0.5, 0.56, 0.625, 0.69, 0.75], model.brightness.show)
        },
        .init(name: "Unlocking", note: "The lock opens after the Mac was unlocked.", group: .levels) { model in
            model.screenDidLock()
            try await wait(0.9)
            model.screenDidUnlock()
            try await wait(2.4)
        },

        // MARK: Notices
        .init(name: "Event soon", note: "Ten minutes ahead, with a button to join.", group: .notices) { model in
            publish([MockData.event], on: model)
            try await wait(4.6)
        },
        .init(name: "Reminder", note: "When it is due.", group: .notices) { model in
            publish(Reminder.activities(for: [Reminder(id: "due", title: "Call the dentist", due: .now, hasTime: true)]), on: model)
            try await wait(4.6)
        },
        .init(name: "Claude works and is done", note: "Working, then done.", group: .notices) { model in
            publish([MockData.working], on: model)
            try await wait(2)
            publish([MockData.done], on: model)
            try await wait(5.4)
        },
        .init(name: "Claude needs you", note: "The hand waves until somebody answers.", group: .notices) { model in
            publish([MockData.agent], on: model)
            try await wait(5.4)
        },
        .init(name: "Screenshot", note: "Ready to be dragged.", group: .notices) { model in
            let file = URL.temporaryDirectory.appending(path: "holm-gallery-screenshot.png")
            if let data = MockData.covers[0].tiffRepresentation { try NSBitmapImageRep(data: data)?.representation(using: .png, properties: [:])?.write(to: file) }
            model.screenshots.onNew?(file)
            try await wait(5.6)
        },
        .init(name: "Download", note: "How far it is, then the finished file.", group: .notices) { model in
            for percent in [38, 39, 40, 41, 42] {
                publish([Activity(id: "download", kind: .downloading, title: "Lecture.mov", detail: "1.3 GB of 3.1 GB", badge: "\(percent)%")], on: model)
                try await wait(0.6)
            }
            publish([], on: model)
            model.downloadDidFinish(URL(filePath: "/System/Applications/Chess.app"))
            try await wait(5.4)
        },
        .init(name: "Processor is busy", note: "Above 90% for two minutes. Said once.", group: .notices) { model in
            var watch = StrainWatch()
            publish(watch.activities(for: SystemReading(processor: 0.95, memory: 0.6, disk: 0.6), processorIsStrained: true, at: .now), on: model)
            try await wait(6)
        },
        .init(name: "Disk is almost full", note: "Said once, and then it leaves.", group: .notices) { model in
            var watch = StrainWatch()
            publish(watch.activities(for: MockData.reading, processorIsStrained: false, at: .now), on: model)
            try await wait(6)
        },

        // MARK: Music
        .init(name: "Music starts", note: "Cover and waves in the closed island.", group: .music) { model in
            MockData.play(on: model)
            try await wait(3)
        },
        .init(name: "Next song", note: "The cover turns over, closed and open.", group: .music) { model in
            MockData.play(on: model)
            try await wait(1.4)
            model.music.show(MockData.nextSong, image: MockData.covers[1])
            try await wait(1.8)
            model.open(.home)
            try await wait(1.4)
            model.music.show(MockData.song, image: MockData.covers[0])
            try await wait(1.8)
            model.close()
            try await wait(0.8)
        },
        .init(name: "A timer beside music", note: "The song splits off into a bubble, and comes back.", group: .music) { model in
            MockData.play(on: model)
            try await wait(1.4)
            model.timer.start(minutes: 25)
            try await wait(2.6)
            model.timer.stop()
            try await wait(1.6)
        },
        .init(name: "Opening two at once", note: "From both sides of the camera into one, and back.", group: .music) { model in
            MockData.play(on: model)
            model.timer.show(MockData.countdown(25, left: 1072))
            try await wait(1.6)
            model.open(.home)
            try await wait(1.6)
            model.close()
            try await wait(2)
        },
        .init(name: "Camera beside a timer", note: "The same with a small bubble.", group: .devices) { model in
            model.timer.show(MockData.countdown(25, left: 1072))
            try await wait(1.4)
            publish(MicrophoneUse.activities(for: [], isMuted: false, cameras: ["FaceTime HD Camera"]), on: model)
            try await wait(2)
            publish([], on: model)
            try await wait(1.4)
        },
        .init(name: "Lyrics", note: "One line follows the other.", group: .music) { model in
            SnapshotScene.all.first { $0.name == "lyrics-page-turn" }?.prepare(model)
            try await wait(8)
        },
        .init(name: "Jump in the lyrics", note: "A click on a line further down, and one further up.", group: .music) { model in
            SnapshotScene.all.first { $0.name == "lyrics" }?.prepare(model)
            try await wait(1.6)
            // The lowest line that can be clicked, and then one that is long gone.
            for position in [36.2, 8.2, 57.0] {
                model.music.seek(to: position)
                try await wait(1.3)
            }
        },

        // MARK: The island itself
        .init(name: "Quick look", note: "The pointer rests on the island and leaves.", group: .island) { model in
            MockData.play(on: model)
            try await wait(1.2)
            model.movePointer(to: .over)
            try await wait(2.2)
            model.movePointer(to: .outside)
            try await wait(1.2)
        },
        .init(name: "Open and close", note: "A click, and a click elsewhere.", group: .island) { model in
            MockData.play(on: model)
            try await wait(1.2)
            model.motion.setPressed(true)
            try await wait(0.12)
            model.motion.setPressed(false)
            model.open(.home)
            try await wait(2.2)
            model.close()
            try await wait(1.2)
        },
        .init(name: "Through the pages", note: "Now, Timer, Calendar, Shelf, Clipboard and Controls.", group: .island) { model in
            MockData.play(on: model)
            MockData.fillControls(on: model)
            model.calendar.show(MockData.week, access: .allowed)
            model.reminders.show(MockData.reminders, access: .allowed)
            model.clipboard.show(MockData.clipboard)
            model.shelf.add([.text("Meet at the ferry at seven"), .link(URL(string: "https://www.apple.com/macos")!, title: "What is new in macOS")])
            model.open(.home)
            try await wait(1.4)
            for _ in 1..<model.pages.count {
                model.turnPage(.next)
                try await wait(1.4)
            }
            model.close()
            try await wait(0.8)
        },
        .init(name: "Dropping something", note: "The island waits for it and says that it has it.", group: .island) { model in
            model.beginDrop()
            try await wait(1.6)
            model.drop([.text("Meet at the ferry at seven")])
            try await wait(2.6)
        },
        .init(name: "All clear", note: "Opened while there is nothing to say.", group: .island) { model in
            model.preferences.home = HomeList([.music])
            model.open(.home)
            try await wait(2.4)
            model.close()
            try await wait(0.8)
        }
    ]
}

// MARK: The window

struct GalleryView: View {
    static let stage = CGSize(width: 640, height: 480)

    @Bindable var gallery: AnimationGallery

    var body: some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(GalleryAnimation.Group.allCases, id: \.self) { group in
                        Text(group.rawValue)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.leading, 10)
                            .padding(.top, 14)
                            .padding(.bottom, 2)
                        ForEach(GalleryAnimation.all.filter { $0.group == group }, id: \.name) { row($0) }
                    }
                }
                .padding([.horizontal, .bottom], 10)
            }
            .frame(width: 230)
            Divider()
            VStack(spacing: 0) {
                GalleryStage(content: GalleryStageContent(model: gallery.model, backdrop: gallery.backdrop, round: gallery.round))
                    .frame(width: Self.stage.width, height: Self.stage.height)
                Divider()
                controls
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .frame(height: Self.stage.height + 76)
    }

    private func row(_ animation: GalleryAnimation) -> some View {
        let isCurrent = animation.name == gallery.current.name
        return Button { gallery.play(animation) } label: {
            Text(animation.name)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .foregroundStyle(isCurrent ? .white : .primary)
                .background(isCurrent ? Color.accentColor : .clear, in: .rect(cornerRadius: 7))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var controls: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(gallery.current.name).font(.headline)
                Text(gallery.current.note).font(.callout).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            Picker("Background", selection: $gallery.backdrop) {
                Text("Color").tag(SnapshotBackdrop.poster)
                Text("Dark").tag(SnapshotBackdrop.dark)
                Text("Light").tag(SnapshotBackdrop.light)
            }
            .labelsHidden()
            .fixedSize()
            Toggle("Loop", isOn: $gallery.repeats)
            Button(gallery.playsAll ? "Stop" : "Play All") { gallery.playAll() }
            Button("Previous", systemImage: "chevron.left") { gallery.step(by: -1) }
                .labelStyle(.iconOnly)
                .keyboardShortcut(.upArrow, modifiers: [])
            Button("Next", systemImage: "chevron.right") { gallery.step(by: 1) }
                .labelStyle(.iconOnly)
                .keyboardShortcut(.downArrow, modifiers: [])
            Button("Replay") { gallery.play(gallery.current) }
                .keyboardShortcut(.space, modifiers: [])
                .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 16)
        .frame(width: Self.stage.width, height: 75)
    }
}

struct GalleryStageContent: View {
    var model: IslandModel
    var backdrop: SnapshotBackdrop
    var round: Int

    var body: some View {
        ZStack {
            SnapshotBackdropView(backdrop: backdrop)
            IslandView(model: model)
                .id(round)
        }
        // The glass is measured against the whole panel. Only its upper part can be seen here.
        .frame(width: IslandLayout.panelSize.width, height: IslandLayout.panelSize.height)
        .frame(width: GalleryView.stage.width, height: GalleryView.stage.height, alignment: .top)
        .clipped()
    }
}

/// A view tree of its own, whose upper edge stands in for that of the screen.
private struct GalleryStage: NSViewRepresentable {
    var content: GalleryStageContent

    func makeNSView(context: Context) -> StageView {
        let view = StageView(rootView: content)
        view.sizingOptions = []
        view.safeAreaRegions = []
        view.clipsToBounds = true
        view.appearance = NSAppearance(named: .darkAqua)
        return view
    }

    func updateNSView(_ view: StageView, context: Context) { view.rootView = content }

    /// Only to look at. A click would open System Settings or a video call.
    final class StageView: NSHostingView<GalleryStageContent> {
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}
#endif
