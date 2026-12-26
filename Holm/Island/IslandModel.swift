import AppKit
import IslandCore
import SwiftUI

/// Joins the activities, the hover state and the outline.
///
/// Nothing here uses `withAnimation`; the views animate the values they show. Two animated changes in one turn
/// make SwiftUI draw the first one while the second is being written, and then the second never reaches the screen.
@Observable
final class IslandModel {
    private(set) var phase = HoverMachine.Phase.closed
    /// Stays open until the user says otherwise.
    private(set) var isPinned = false
    private(set) var screen = IslandScreen.home
    /// The page that deeper screens lead back to.
    private(set) var page = IslandScreen.home
    /// Which way the content slides when the screen changes.
    private(set) var movesForward = true
    /// Only a change between pages slides. Opening and closing fade.
    @ObservationIgnored private(set) var isTurningPage = false
    /// The island was opened from the music, so its player shows even if the Now page goes without it.
    private(set) var callsPlayer = false
    private(set) var announced: Activity?
    enum Level { case volume, brightness }
    /// Takes the place of everything else for a moment while two fingers or the keys change it.
    private(set) var shownLevel: Level? {
        didSet { if (shownLevel == nil) != (oldValue == nil) { moveOutline() } }
    }
    enum Lock { case closed, open }
    /// Stands alone in the closed island while the Mac is locked, and for a moment after that.
    private(set) var lock: Lock? {
        didSet { if (lock == nil) != (oldValue == nil) { moveOutline() } }
    }
    /// Light around the island for a moment.
    private(set) var glow: Glow?
    /// Sent away for a while from the menu. Something important brings the island back.
    private(set) var isHidden = false {
        didSet { if isHidden != oldValue { onHiddenChange?() } }
    }
    /// Resting on the bubble, or on the right side of a camera housing, shows what is in it. Decided while the island is closed, because then the bubble is there.
    @ObservationIgnored var pointsAtSecond = false
    var notch: NotchGeometry? {
        didSet { if notch != oldValue { moveOutline() } }
    }
    let motion = FluidMotion(layout: .closed(width: nil, second: nil))

    let timer: TimerStore
    let stopwatch: StopwatchStore
    let calendar: CalendarStore
    let reminders: ReminderStore
    let shelf: ShelfStore
    let clipboard: ClipboardStore
    let screenshots: ScreenshotStore
    let downloads: DownloadStore
    let disks: DiskStore
    let audio: AudioStore
    let microphone: MicrophoneStore
    let camera: CameraStore
    let brightness: BrightnessStore
    let awake: AwakeStore
    let system: SystemStore
    let music: MusicStore
    let lyrics: LyricsStore
    let preferences: Preferences
    let shortcut: ShortcutStore
    let levelKeys = LevelKeys()
    let quickEntry = QuickEntryStore()
    let dictation = DictationStore()
    let translation = TranslationStore()
    let keySounds: KeySoundStore
    let sleepTimer: SleepTimerStore
    private let agents: AgentStore
    private let locks: LockStore
    private let connection: ConnectionStore
    private let feed = ActivityFeed()

    // Answered and heard by whoever owns the window.
    /// Whether the island can be seen right now. It stays away from full-screen apps.
    @ObservationIgnored var isOnScreen: () -> Bool = { false }
    @ObservationIgnored var onPhaseChange: (() -> Void)?
    @ObservationIgnored var onHiddenChange: (() -> Void)?
    @ObservationIgnored var onLockChange: ((_ isLocked: Bool) -> Void)?
    /// The screen or the place among full-screen apps may be another one now.
    @ObservationIgnored var onPlacementChange: (() -> Void)?
    @ObservationIgnored var onOpenSettings: (() -> Void)?

    @ObservationIgnored private var hover = HoverMachine()
    /// Remembered for every screen, so the outline sets off for the right size at once.
    @ObservationIgnored private var contentHeights: [IslandScreen: Double] = [.lyrics: LyricsScreen.height, .quickEntry: 52 + 2 * IslandLayout.openPadding]
    @ObservationIgnored private var coverTop = IslandLayout.openPadding
    @ObservationIgnored private var lastCover: (phase: HoverMachine.Phase, isInBubble: Bool)?
    private let hoverDeadline = Schedule()
    private let endOfHiding = Schedule()
    private let endOfLevel = Schedule()
    private let endOfGlow = Schedule()
    private let endOfLock = Schedule()
    /// Counted by the line for something new, which closes by itself once it is saved.
    let endOfEntry = Schedule()

    init(
        timer: TimerStore = TimerStore(), stopwatch: StopwatchStore = StopwatchStore(), calendar: CalendarStore = CalendarStore(), reminders: ReminderStore = ReminderStore(), shelf: ShelfStore = ShelfStore(), agents: AgentStore = AgentStore(),
        audio: AudioStore = AudioStore(), microphone: MicrophoneStore = MicrophoneStore(), camera: CameraStore = CameraStore(), brightness: BrightnessStore = BrightnessStore(), awake: AwakeStore = AwakeStore(), system: SystemStore = SystemStore(),
        music: MusicStore = MusicStore(), lyrics: LyricsStore = LyricsStore(), preferences: Preferences = Preferences(), shortcut: ShortcutStore = ShortcutStore(),
        clipboard: ClipboardStore = ClipboardStore(), screenshots: ScreenshotStore = ScreenshotStore(), downloads: DownloadStore = DownloadStore(),
        disks: DiskStore = DiskStore(), connection: ConnectionStore = ConnectionStore(), locks: LockStore = LockStore(), keySounds: KeySoundStore = KeySoundStore()
    ) {
        self.timer = timer
        self.stopwatch = stopwatch
        self.calendar = calendar
        self.reminders = reminders
        self.shelf = shelf
        self.agents = agents
        self.audio = audio
        self.microphone = microphone
        self.camera = camera
        self.brightness = brightness
        self.awake = awake
        self.system = system
        self.music = music
        self.lyrics = lyrics
        sleepTimer = SleepTimerStore(music: music, audio: audio)
        self.preferences = preferences
        self.shortcut = shortcut
        self.clipboard = clipboard
        self.screenshots = screenshots
        self.downloads = downloads
        self.disks = disks
        self.connection = connection
        self.locks = locks
        self.keySounds = keySounds
        motion.onSettle = { [weak self] in self?.swipeDidSettle() }
        feed.onRefresh = { [weak self] in self?.feedDidRefresh(news: $0, at: $1) }
        preferences.onChange = { [weak self] in
            self?.adoptPreferences()
            self?.feed.refresh()
            self?.onPlacementChange?()
        }
        adoptPreferences()
        connectSources()
        startSources()
    }

    private func connectSources() {
        shortcut.onPress = { [weak self] in self?.toggle() }
        levelKeys.onPress = { [weak self] in self?.press($0, isFine: $1) ?? false }
        timer.onChange = { [weak self] in self?.publish($0, from: "timer") }
        timer.onStart = { [weak self] in
            guard let self else { return }
            shine(Glow(color: timer.color, strength: 0.3))
        }
        stopwatch.onChange = { [weak self] in self?.publish($0, from: "stopwatch") }
        calendar.onChange = { [weak self] in self?.publish($0, from: "calendar") }
        reminders.onChange = { [weak self] in self?.publish($0, from: "reminders") }
        microphone.onChange = { [weak self] in
            self?.publishCapture()
            self?.keySounds.isInCall = self?.microphone.programs.isEmpty == false
        }
        dictation.onText = { [weak self] in self?.quickEntry.write($0) }
        camera.onChange = { [weak self] in
            guard let self else { return }
            publishCapture()
            // Seen even by somebody who looks elsewhere.
            if !camera.cameras.isEmpty, preferences.shows(.microphone) { shine(Glow(color: .islandCamera, strength: 0.35)) }
        }
        awake.onChange = { [weak self] in self?.publish($0, from: "awake") }
        agents.onChange = { [weak self] in self?.publish($0, from: "agents") }
        system.onChange = { [weak self] in self?.publish($0, from: "system") }
        system.onNotice = { [weak self] in self?.notify($0, for: $0.kind == .batteryLow ? HoverMachine.screenshotDuration : HoverMachine.noticeDuration + 0.6) }
        audio.onNotice = { [weak self] in self?.notify($0) }
        audio.onNoticeUpdate = { [weak self] in self?.update($0) }
        audio.onVolumeChange = { [weak self] in self?.levelDidChange(.volume) }
        brightness.onChange = { [weak self] in self?.levelDidChange(.brightness) }
        music.onChange = { [weak self] in self?.publish($0, from: "music") }
        music.onProgress = { [weak self] in self?.sleepTimer.follow() }
        music.onNewCover = { [weak self] color in
            // Barely there, and never on top of a light that means something.
            guard let self, preferences.shows(.music), showsCover, glow == nil else { return }
            shine(Glow(color: Color(nsColor: color), strength: 0.12))
        }
        downloads.onChange = { [weak self] in self?.publish($0, from: "downloads") }
        downloads.onFinish = { [weak self] in self?.downloadDidFinish($0) }
        connection.onNotice = { [weak self] in self?.notify($0, for: HoverMachine.announcementDuration) }
        disks.onNotice = { [weak self] in self?.notify($0, for: $0.action == nil ? HoverMachine.noticeDuration : HoverMachine.screenshotDuration) }
        locks.onChange = { [weak self] in
            self?.onLockChange?($0)
            $0 ? self?.screenDidLock() : self?.screenDidUnlock()
        }
        screenshots.onNew = { [weak self] url in Task { await self?.collect(url) } }
    }

    private func startSources() {
        shortcut.start()
        publish(timer.activities, from: "timer")
        publish(stopwatch.activities, from: "stopwatch")
        calendar.start()
        reminders.start()
        agents.start()
        system.start()
        audio.start()
        microphone.start()
        camera.start()
        brightness.start()
        music.start()
        connection.start()
        Task { await shelf.restore(readsScreenshots: preferences.collectsScreenshots) }
        keySounds.start()
        disks.start()
        locks.start()
        if preferences.keepsClipboard { clipboard.resume() }
        if preferences.collectsScreenshots { screenshots.start() }
        SoundLevels.shared.turn(preferences.followsSound)
        if preferences.showsDownloads { downloads.start() }
        feed.followClock()
    }

    /// A clock has more to press than the quick look has room for, so the pointer opens the Now page.
    private var hoverAction: HoverMachine.Action {
        preferences.hoverAction == .peek && phase == .closed && focus?.kind.isClock == true ? .open : preferences.hoverAction
    }

    private func adoptPreferences() {
        hover.hoverAction = hoverAction
        levelKeys.isOn = preferences.hidesSystemLevels && (preferences.showsVolume || preferences.showsBrightness)
        feed.hidden = ActivityGroup.kinds(in: preferences.hiddenGroups)
    }

    // MARK: What the user turns on

    func keepClipboard(_ isOn: Bool) {
        preferences.keepsClipboard = isOn
        isOn ? clipboard.turnOn() : clipboard.turnOff()
    }

    func showLyrics(_ isOn: Bool) {
        preferences.showsLyrics = isOn
        if !isOn { lyrics.forget() }
    }

    /// Camera and microphone are mostly one call, so they are one thing.
    private func publishCapture() {
        publish(MicrophoneUse.activities(for: microphone.programs, isMuted: microphone.isMuted, cameras: camera.cameras), from: "microphone")
    }

    func translate(_ text: String) {
        translation.translate(text)
        open(.translation)
    }

    /// The words in a picture on the shelf.
    func translate(textIn file: URL) {
        Task {
            guard let text = await TextReader.text(in: file) else { return shelf.copyText(in: file) }
            translate(text)
        }
    }

    func followSound(_ isOn: Bool) {
        preferences.followsSound = isOn
        SoundLevels.shared.turn(isOn)
    }

    func collectScreenshots(_ isOn: Bool) {
        preferences.collectsScreenshots = isOn
        isOn ? screenshots.start() : screenshots.stop()
    }

    func showDownloads(_ isOn: Bool) {
        preferences.showsDownloads = isOn
        isOn ? downloads.start() : downloads.stop()
    }

    func downloadDidFinish(_ url: URL) {
        notify(
            Activity(id: "download-\(url.lastPathComponent)", kind: .downloadFinished, title: url.lastPathComponent, detail: "Downloaded", action: .addToShelf(url)),
            for: HoverMachine.screenshotDuration
        )
    }

    private func collect(_ url: URL) async {
        guard await shelf.addScreenshot(url) else { return }
        notify(
            Activity(id: "screenshot-\(url.lastPathComponent)", kind: .screenshotTaken, title: "Screenshot", detail: "Drag it from here"),
            for: HoverMachine.screenshotDuration
        )
    }

    // MARK: What the island looks like

    var isOpen: Bool { phase == .open }
    var activities: [Activity] { feed.activities }

    /// Typing stays with the other app while the panel is only open because of the pointer.
    var wantsKeyboard: Bool { isOpen && !hover.closesOnExit }

    var layout: IslandLayout {
        switch phase {
        case .closed where lock != nil:
            return notch.map { .closed(around: $0, side: NotchGeometry.sideWidth) } ?? .closed(width: ClosedMetrics.alone, second: nil)
        case .closed:
            if let notch {
                return .closed(around: notch, side: resting.first.map { ClosedMetrics.side(for: $0, hasSecond: second != nil) })
            }
            return .closed(width: resting.first.map(ClosedMetrics.width), second: second?.kind)
        case .announcement where shownLevel != nil, .peek where shownLevel != nil: return .level(notch: notch)
        case .announcement, .peek: return .peek(notch: notch)
        case .receiving: return .receiving(notch: notch)
        case .open where screen == .lyrics:
            return .open(contentHeight: contentHeights[screen] ?? 180, coverTop: IslandLayout.openPadding, coverSize: IslandLayout.lyricsCover, notch: notch)
        case .open: return .open(contentHeight: contentHeights[screen] ?? 180, coverTop: coverTop, notch: notch)
        }
    }

    // MARK: Activities

    func publish(_ list: [Activity], from source: String) { feed.publish(list, from: source) }

    func perform(_ action: Activity.Action) {
        switch action {
        case .join(let url): NSWorkspace.shared.open(url)
        case .completeReminder(let id): Task { await reminders.complete(id) }
        case .stopTimer: timer.stop()
        case .pauseTimer: timer.pause()
        case .resumeTimer: timer.resume()
        case .startBreak, .startFocus: timer.startNextPhase()
        case .togglePlayback: music.send(.toggle)
        case .letSleep: awake.stop()
        case .muteMicrophone: microphone.mute()
        case .unmuteMicrophone: microphone.unmute()
        case .addToShelf(let url):
            shelf.add([.file(url)])
            open(.shelf)
        case .eject(let url): disks.eject(url)
        }
    }

    private func feedDidRefresh(news: Activity?, at now: Date) {
        if let news { announce(news, at: now) }
        moveOutline()
    }

    private func announce(_ activity: Activity, at now: Date) {
        if activity.kind.isImportant { unhide() }
        if activity.kind == .timerFinished, activity.hasJustBegun(at: now) { celebrateEnd(of: activity) }
        guard !isOpen, phase != .peek else { return }
        announced = activity
        updateHover { $0.announce(at: $1) }
        // A short notice may have been there already, and then the phase does not change.
        onPlacementChange?()
    }

    /// Shows what was connected, unless the island already has something to say.
    func notify(_ notice: Activity, for duration: Double = HoverMachine.noticeDuration) {
        guard !isHidden, preferences.shows(ActivityGroup(notice.kind)) else { return }
        let isAnswer = notice.kind == .diskEjected
        guard phase == .closed || (phase == .announcement && announced?.kind.isNotice == true) || (isAnswer && phase == .peek) else { return }
        announced = notice
        updateHover { $0.announce(at: $1, for: duration, isAnswer: isAnswer) }
        // A screenshot has its own flash.
        guard notice.kind != .screenshotTaken else { return }
        shine(Glow(color: notice.kind.tint, strength: 0.3))
    }

    /// Adds something to a notice that is still there. Once it is gone, nothing comes back for it.
    private func update(_ notice: Activity) {
        guard phase == .announcement, announced?.id == notice.id else { return }
        announced = notice
        updateHover { $0.announce(at: $1, for: HoverMachine.noticeDuration) }
    }

    /// The color says what comes next: green for a break, orange for focus.
    private func celebrateEnd(of activity: Activity) {
        shine(Glow(color: activity.action == .startBreak ? .islandBreak : .islandTimer, strength: 0.42))
        if preferences.playsSound { playEndSound() }
    }

    func playEndSound() { NSSound(named: "Glass")?.play() }

    func shine(_ glow: Glow) {
        self.glow = glow
        endOfGlow.once(after: Glow.duration + 0.2) { [weak self] in self?.glow = nil }
    }

    // MARK: Locking

    /// Nobody sees the island now. The lock is already there when the desktop comes back.
    func screenDidLock() {
        guard preferences.showsUnlocking else { return }
        close()
        endOfLock.cancel()
        lock = .closed
    }

    func screenDidUnlock() {
        guard preferences.showsUnlocking, phase == .closed else { return lock = nil }
        lock = .closed
        // The desktop fades in first.
        endOfLock.once(after: 0.45) { [weak self] in
            guard let self, lock != nil else { return }
            lock = .open
            endOfLock.once(after: 1.1) { [weak self] in self?.lock = nil }
        }
    }

    // MARK: Hiding

    func hide() {
        close()
        isHidden = true
        endOfHiding.once(after: 3600) { [weak self] in self?.isHidden = false }
    }

    func unhide() {
        endOfHiding.cancel()
        isHidden = false
    }

    // MARK: Opening and closing

    /// The first launch explains itself once.
    func welcome() {
        guard !preferences.hasSeenWelcome else { return }
        open(.welcome)
    }

    func openSettings() {
        close()
        onOpenSettings?()
    }

    /// Opens the page of whatever the island shows right now.
    func open() { open(choosePage(for: focus)) }

    func openSecond() { open(choosePage(for: second)) }

    private func choosePage(for activity: Activity?) -> IslandScreen {
        callsPlayer = activity?.kind == .music
        // A running clock is on the Now page as well, together with everything else that goes on.
        guard let kind = activity?.kind, !kind.isClock, let screen = kind.screen, pages.contains(screen) else { return .home }
        return screen
    }

    func open(_ screen: IslandScreen) {
        unhide()
        if isSwiping {
            motion.dropPage()
            abandonSwipe()
        }
        // Going on from the introduction ends it as much as closing it does.
        if isOpen, self.screen == .welcome, screen != .welcome { preferences.hasSeenWelcome = true }
        isTurningPage = isOpen
        movesForward = screen.rawValue > self.screen.rawValue
        // Emptied at the beginning and not at the end, where the words still fade out.
        if screen == .quickEntry, !isOpen || self.screen != .quickEntry { quickEntry.clear() }
        self.screen = screen
        if screen.isPage { page = screen }
        updateHover { machine, _ in machine.open() }
        // Between two pages only the size changes.
        moveOutline()
    }

    // MARK: Two fingers on the open island

    /// Pages that are beside the current one while fingers move them, until everything rests again.
    private var neighbors: Set<IslandScreen> = []
    private(set) var isSwiping = false
    @ObservationIgnored private var swipeStart = 0.0

    var mounted: [IslandScreen] {
        neighbors.isEmpty ? [screen] : neighbors.union([screen]).sorted { $0.rawValue < $1.rawValue }
    }

    private func page(_ turn: SwipeTracker.Turn) -> IslandScreen? {
        let index = (pages.firstIndex(of: page) ?? 0) + (turn == .next ? 1 : -1)
        return pages.indices.contains(index) ? pages[index] : nil
    }

    func beginSwipe() {
        guard showsPages else { return }
        isSwiping = true
        isTurningPage = false
        // A page that is still on its way is caught where it is.
        swipeStart = motion.page.value
        moveSwipe(by: 0)
    }

    func moveSwipe(by translation: Double) {
        guard isSwiping, isOpen else { return }
        let width = IslandLayout.openWidth
        var offset = swipeStart + translation
        let neighbor = offset == 0 ? nil : page(offset < 0 ? .next : .previous)
        offset = neighbor == nil ? PageDrag.resisted(offset, limit: 56) : offset.clamped(to: -width...width)
        if let neighbor, !neighbors.contains(neighbor) {
            neighbors.insert(neighbor)
            // The cover may have come with it.
            moveOutline()
        }
        let own = openHeight(of: screen) ?? motion.height.value
        let other = neighbor.flatMap(openHeight) ?? own
        motion.drag(page: offset, height: own + (other - own) * abs(offset) / width)
    }

    func endSwipe(_ turn: SwipeTracker.Turn?, velocity: Double) {
        guard isSwiping, isOpen else { return }
        guard let turn, let next = page(turn) else {
            motion.release(shift: 0, velocity: page(velocity < 0 ? .next : .previous) == nil ? 0 : velocity)
            return
        }
        Haptics.turn()
        neighbors.insert(screen)
        neighbors.remove(next)
        movesForward = turn == .next
        screen = next
        page = next
        moveOutline()
        motion.release(shift: turn == .next ? IslandLayout.openWidth : -IslandLayout.openWidth, velocity: velocity)
    }

    private func swipeDidSettle() {
        guard isSwiping else { return }
        isSwiping = false
        neighbors = []
        moveOutline()
    }

    private func openHeight(of screen: IslandScreen) -> Double? {
        contentHeights[screen].map { IslandLayout.open(contentHeight: $0, coverTop: coverTop, notch: notch).height }
    }

    /// Something else decides from here, such as a click on a tab.
    private func abandonSwipe() {
        guard isSwiping else { return }
        // The cover of a page that was only beside this one must not fly across it.
        if screen != .home { lastCover = nil }
        isSwiping = false
        neighbors = []
    }

    func pullClosed(by distance: Double) {
        // Letting go always counts, even if the island opened in the meantime.
        guard distance != 0 else { return motion.letGoOfPull() }
        guard preferences.usesGestures, !isOpen, phase != .receiving, preferences.shows(.music), music.canSkip, !IslandMotion.reduceMotion else { return }
        motion.pull(to: PageDrag.resisted(distance, limit: 24))
    }

    /// One pull changes one thing, however far it goes on.
    @ObservationIgnored private var hasPulled = false

    /// The mouse pulls the open island down: it stays open from then on, or goes if it already did.
    func pullOpen(by distance: Double) {
        guard isOpen, showsPages, !isSwiping, !hasPulled else { return }
        guard DropPull.letsGo(at: distance) else {
            if !IslandMotion.reduceMotion { motion.stretch(to: DropPull.reach(for: distance)) }
            return
        }
        hasPulled = true
        Haptics.turn()
        motion.letGoOfStretch(snaps: true)
        isPinned ? close() : pin()
    }

    func pin() {
        updateHover { machine, _ in machine.pin() }
    }

    func unpin() {
        updateHover { $0.unpin(at: $1) }
    }

    /// The mouse pulls the closed island down like a drop. Nil lets go.
    func pullDrop(by distance: Double?) {
        if let distance, isOpen {
            // The island opened under the press.
            motion.letGoOfDrop(tears: false)
            return pullOpen(by: distance)
        }
        if distance == nil {
            hasPulled = false
            motion.letGoOfStretch(snaps: false)
        }
        guard let distance, !hasPulled, phase != .receiving, !IslandMotion.reduceMotion else { return motion.letGoOfDrop(tears: false) }
        guard DropPull.letsGo(at: distance) else {
            let reach = DropPull.reach(for: distance)
            return reach > 0 ? motion.pullDrop(to: reach) : motion.letGoOfDrop(tears: false)
        }
        hasPulled = true
        Haptics.turn()
        open()
        motion.letGoOfDrop(tears: true)
    }

    func turnPage(_ turn: SwipeTracker.Turn) {
        guard showsPages, let next = page(turn) else { return }
        Haptics.turn()
        open(next)
    }

    /// An arrow key. Below the pages, such as in the lyrics, it has another use.
    func turnPage(_ turn: SwipeTracker.Turn, isRepeat: Bool) -> Bool {
        guard showsPages else { return false }
        // A key that is held would rush to the end.
        guard !isRepeat else { return true }
        if let next = page(turn) { open(next) } else { bump(turn) }
        return true
    }

    /// There is no page on that side. The one that is there gives way a little and comes back.
    private func bump(_ turn: SwipeTracker.Turn) {
        guard !isSwiping, !IslandMotion.reduceMotion else { return }
        beginSwipe()
        motion.release(shift: 0, velocity: turn == .next ? -420 : 420)
    }

    // MARK: Two fingers on the closed island

    func perform(_ event: ClosedGesture.Event) {
        guard preferences.usesGestures, phase != .receiving, !isOpen else { return }
        switch event {
        case .skip(let turn):
            guard preferences.shows(.music), music.canSkip else { return }
            Haptics.turn()
            music.skip(turn)
        case .level(let points):
            guard let old = audio.volume else { return }
            let new = LevelGeometry.clamp(old + points / 260)
            if LevelNotch.isCrossed(from: old, to: new) { Haptics.step() }
            if new != old { audio.setVolume(new) }
            show(.volume)
        }
    }

    /// Takes a key only if the change can be seen here. Otherwise macOS does it and shows it.
    private func press(_ key: LevelKey, isFine: Bool) -> Bool {
        guard !isHidden, isOnScreen(), phase != .receiving else { return false }
        if key.isBrightness {
            guard preferences.showsBrightness, !isOpen, brightness.press(key, isFine: isFine) else { return false }
        } else {
            let showsSlider = screen == .controls || (screen == .home && preferences.home.shown.contains(.sound))
            guard preferences.showsVolume, !isOpen || showsSlider, audio.press(key, isFine: isFine) else { return false }
        }
        if !isOpen { show(key.isBrightness ? .brightness : .volume) }
        return true
    }

    private func levelDidChange(_ level: Level) {
        guard level == .volume ? preferences.showsVolume : preferences.showsBrightness else { return }
        guard !isHidden, !isOpen, phase != .receiving else { return }
        show(level)
    }

    private func show(_ level: Level) {
        shownLevel = level
        // Without a quick look there is no room for the level, so the island makes some.
        // A key that is held keeps it.
        if phase == .closed || (phase == .announcement && announced == nil) {
            announced = nil
            updateHover { $0.announce(at: $1, for: HoverMachine.noticeDuration) }
        }
        endOfLevel.once(after: 1.2) { [weak self] in
            guard let self else { return }
            shownLevel = nil
            if phase == .announcement, announced == nil { close() }
        }
    }

    func close() {
        updateHover { machine, _ in machine.close() }
    }

    func toggle() {
        isOpen ? close() : open()
    }

    func movePointer(to pointer: HoverMachine.Pointer) {
        let action = hoverAction
        updateHover { machine, now in
            machine.hoverAction = action
            machine.movePointer(to: pointer, at: now)
        }
    }

    // MARK: Dropping files

    func beginDrop() {
        if phase != .receiving { shelf.clearReceipt() }
        updateHover { machine, _ in machine.beginDrop() }
    }

    func cancelDrop() {
        updateHover { $0.endDrop(accepted: false, at: $1) }
    }

    func drop(_ items: [ShelfItem]) {
        shelf.add(items)
        if isOpen {
            open(.shelf)
        } else {
            updateHover { $0.endDrop(accepted: true, at: $1) }
        }
    }

    /// The panel is as tall as its content.
    func contentHeightChanged(to height: Double, on screen: IslandScreen) {
        guard height > 0, abs(height - (contentHeights[screen] ?? 0)) > 0.5 else { return }
        contentHeights[screen] = height
        moveOutline()
    }

    /// The player can stand anywhere on the Now page.
    func coverMoved(to top: Double) {
        guard abs(top - coverTop) > 0.5 else { return }
        coverTop = top
        moveOutline()
    }

    private func updateHover(_ change: (inout HoverMachine, Double) -> Void) {
        let before = hover
        change(&hover, ProcessInfo.processInfo.systemUptime)
        // Most movements of the pointer end here.
        guard hover != before else { return }
        if hover.nextDeadline != before.nextDeadline { scheduleTick() }
        if hover.isPinned != isPinned { isPinned = hover.isPinned }
        guard hover.phase != phase else { return }
        if isOpen, screen == .welcome { preferences.hasSeenWelcome = true }
        if hover.phase == .open, hover.closesOnExit {
            screen = choosePage(for: focus)
            page = screen
        }
        if hover.phase == .open {
            music.readPosition()
            music.readModes()
        }
        isTurningPage = false
        abandonSwipe()
        phase = hover.phase
        // Whoever opens the island wants to see something else.
        if phase != .closed { lock = nil }
        moveOutline()
        onPhaseChange?()
    }

    /// The pointer may rest without sending another event, so deadlines need their own wake-up.
    private func scheduleTick() {
        guard let deadline = hover.nextDeadline else { return hoverDeadline.cancel() }
        hoverDeadline.once(after: max(deadline - ProcessInfo.processInfo.systemUptime, 0)) { [weak self] in
            self?.updateHover { $0.tick(at: max($1, deadline)) }
        }
    }

    private func moveOutline() {
        let layout = layout
        guard showsCover else {
            lastCover = nil
            motion.move(to: layout, cover: .leaves)
            return
        }
        let isInBubble = phase == .closed && second?.kind == .music
        // Between the closed island and its bubble the cover would cross the text, and between two sides the camera.
        let changesSides = lastCover?.phase == .closed && phase == .closed && lastCover?.isInBubble != isInBubble
        let isNew = lastCover == nil || changesSides
        lastCover = (phase, isInBubble)
        motion.move(to: layout, cover: isNew ? .appears : .travels)
    }
}
