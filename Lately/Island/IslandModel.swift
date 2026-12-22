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
    private(set) var screen = IslandScreen.home
    /// The page that deeper screens lead back to.
    private(set) var page = IslandScreen.home
    /// Which way the content slides when the screen changes.
    private(set) var movesForward = true
    /// Everything worth showing right now, most important first.
    private(set) var activities: [Activity] = []
    private(set) var announced: Activity?
    /// The volume stands in the quick look while two fingers change it.
    private(set) var showsLevel = false {
        didSet { if showsLevel != oldValue { moveOutline() } }
    }
    /// Light around the island for a moment.
    private(set) var glow: Glow?
    var notch: NotchGeometry? {
        didSet { if notch != oldValue { moveOutline() } }
    }

    let timer: TimerStore
    let calendar: CalendarStore
    let shelf = ShelfStore()
    let clipboard: ClipboardStore
    let screenshots: ScreenshotStore
    let audio: AudioStore
    let system: SystemStore
    let music: MusicStore
    let preferences: Preferences
    let shortcut: ShortcutStore
    let volumeKeys = VolumeKeys()
    /// Whether the island can be seen right now. It stays away from full-screen apps.
    @ObservationIgnored var isOnScreen: () -> Bool = { false }

    @ObservationIgnored private let agents: AgentStore

    @ObservationIgnored let motion = FluidMotion(layout: .closed(isQuiet: true, notch: nil))
    @ObservationIgnored var onPhaseChange: (() -> Void)?
    /// Sent away for a while from the menu. Something important brings the island back.
    private(set) var isHidden = false {
        didSet { if isHidden != oldValue { onHiddenChange?() } }
    }
    @ObservationIgnored var onHiddenChange: (() -> Void)?
    /// The screen or the place among full-screen apps may be another one now.
    @ObservationIgnored var onPlacementChange: (() -> Void)?
    @ObservationIgnored private var hideTask: Task<Void, Never>?
    @ObservationIgnored var onOpenSettings: (() -> Void)?
    @ObservationIgnored private var hover = HoverMachine()
    @ObservationIgnored private var board = ActivityBoard()
    @ObservationIgnored private var limiter = AnnouncementLimiter()
    /// Remembered for every screen, so the outline sets off for the right size at once.
    @ObservationIgnored private var contentHeights: [IslandScreen: Double] = [:]
    @ObservationIgnored private var coverTop = IslandLayout.openPadding
    @ObservationIgnored private var lastCover: (phase: HoverMachine.Phase, isInBubble: Bool)?
    /// Only a change between pages slides. Opening and closing fade.
    @ObservationIgnored private(set) var isTurningPage = false
    @ObservationIgnored private var hoverTask: Task<Void, Never>?
    @ObservationIgnored private var clockTasks: [Task<Void, Never>] = []
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var levelTask: Task<Void, Never>?
    @ObservationIgnored private var glowTask: Task<Void, Never>?

    init(
        timer: TimerStore = TimerStore(), calendar: CalendarStore = CalendarStore(), agents: AgentStore = AgentStore(),
        audio: AudioStore = AudioStore(), system: SystemStore = SystemStore(),
        music: MusicStore = MusicStore(), preferences: Preferences = Preferences(), shortcut: ShortcutStore = ShortcutStore(),
        clipboard: ClipboardStore = ClipboardStore(), screenshots: ScreenshotStore = ScreenshotStore()
    ) {
        self.timer = timer
        self.calendar = calendar
        self.agents = agents
        self.audio = audio
        self.system = system
        self.music = music
        self.preferences = preferences
        self.shortcut = shortcut
        self.clipboard = clipboard
        self.screenshots = screenshots
        hover.hoverAction = preferences.hoverAction
        preferences.onChange = { [weak self] in self?.applyPreferences() }
        motion.onSettle = { [weak self] in self?.swipeDidSettle() }
        shortcut.onPress = { [weak self] in self?.toggle() }
        shortcut.start()
        timer.onChange = { [weak self] in self?.publish($0, from: "timer") }
        publish(timer.activities, from: "timer")
        calendar.onChange = { [weak self] in self?.publish($0, from: "calendar") }
        calendar.start()
        agents.onChange = { [weak self] in self?.publish($0, from: "agents") }
        agents.start()
        system.onChange = { [weak self] in self?.publish($0, from: "system") }
        system.onNotice = { [weak self] in self?.notify($0) }
        system.start()
        audio.onNotice = { [weak self] in self?.notify($0) }
        audio.onVolumeChange = { [weak self] in
            guard let self, preferences.showsVolume, !isHidden, !isOpen, phase != .receiving else { return }
            showLevel()
        }
        audio.start()
        volumeKeys.onPress = { [weak self] in self?.press($0, isFine: $1) ?? false }
        volumeKeys.isOn = preferences.showsVolume && preferences.hidesSystemVolume
        music.onChange = { [weak self] in self?.publish($0, from: "music") }
        music.onNewCover = { [weak self] color in
            // Barely there, and never on top of a light that means something.
            guard let self, preferences.shows(.music), showsCover, glow == nil else { return }
            shine(Glow(color: Color(nsColor: color), strength: 0.12))
        }
        music.start()
        if preferences.keepsClipboard { clipboard.resume() }
        screenshots.onNew = { [weak self] url in Task { await self?.collect(url) } }
        if preferences.collectsScreenshots { screenshots.start() }
        refreshAfterClockChanges()
    }

    // MARK: What the user turns on

    func keepClipboard(_ isOn: Bool) {
        preferences.keepsClipboard = isOn
        isOn ? clipboard.turnOn() : clipboard.turnOff()
    }

    func collectScreenshots(_ isOn: Bool) {
        preferences.collectsScreenshots = isOn
        isOn ? screenshots.start() : screenshots.stop()
    }

    private func collect(_ url: URL) async {
        guard await shelf.addScreenshot(url) else { return }
        notify(
            Activity(id: "screenshot-\(url.lastPathComponent)", kind: .screenshotTaken, title: "Screenshot", detail: "Drag it from here"),
            for: HoverMachine.screenshotDuration
        )
    }

    var isOpen: Bool { phase == .open }

    /// Typing stays with the other app while the panel is only open because of the pointer.
    var wantsKeyboard: Bool { isOpen && !hover.closesOnExit }

    /// The one thing the island talks about while it is not open.
    var focus: Activity? {
        switch phase {
        case .announcement: announced ?? activities.first
        case .closed where pointsAtSecond, .peek where pointsAtSecond: second ?? activities.first
        default: activities.first
        }
    }

    /// Sits in the bubble beside the closed island.
    var second: Activity? { activities.count > 1 ? activities[1] : nil }

    /// Resting on the bubble shows what is in it. Decided while the island is closed, because then the bubble is there.
    @ObservationIgnored var pointsAtSecond = false

    /// The most important thing without a page of its own. The player leaves it one line.
    var homeless: Activity? {
        activities.first { $0.kind.screen.map { !$0.isPage } ?? true }
    }

    var pages: [IslandScreen] {
        IslandScreen.pages.filter { $0 != .calendar || preferences.shows(.calendar) }
    }

    /// What goes on behind the dot of a page.
    func news(on page: IslandScreen) -> Activity? {
        activities.first { $0.kind != .music && $0.kind.screen == page }
    }

    var showsPages: Bool { isOpen && screen.isPage }

    /// The island was opened from the music, so its player shows even if the Now page goes without it.
    private(set) var callsPlayer = false

    var showsPlayer: Bool { music.state != nil && preferences.shows(.music) && (callsPlayer || preferences.home.shown.contains(.music)) }

    /// The cover is one view that travels between all sizes of the island.
    var showsCover: Bool {
        switch phase {
        case .closed: activities.prefix(2).contains { $0.kind == .music }
        case .announcement, .peek: focus?.kind == .music && !showsLevel
        case .receiving: false
        case .open: mounted.contains(.home) && showsPlayer
        }
    }

    var layout: IslandLayout {
        switch phase {
        case .closed:
            let width = activities.first.map(ClosedMetrics.width) ?? 0
            let closed = IslandLayout.closed(isQuiet: activities.isEmpty, width: width, hasSecond: second != nil, notch: notch)
            return second?.kind == .music ? closed.withCoverInBubble : closed
        case .announcement, .peek: return .peek(notch: notch)
        case .receiving: return .receiving(notch: notch)
        case .open: return .open(contentHeight: contentHeights[screen] ?? 180, coverTop: coverTop, notch: notch)
        }
    }

    // MARK: Activities

    func publish(_ list: [Activity], from source: String) {
        board.publish(list, from: source)
        refresh()
    }

    func perform(_ action: Activity.Action) {
        switch action {
        case .join(let url): NSWorkspace.shared.open(url)
        case .stopTimer: timer.stop()
        case .pauseTimer: timer.pause()
        case .resumeTimer: timer.resume()
        case .startBreak, .startFocus: timer.startNextPhase()
        case .togglePlayback: music.send(.toggle)
        }
    }

    private func refresh() {
        let now = Date.now
        let ranked = board.ranked(at: now, hiding: ActivityGroup.kinds(in: preferences.hiddenGroups))
        if ranked != activities {
            activities = ranked
        }
        if let activity = limiter.next(in: ranked, at: now) {
            if activity.kind.isImportant { unhide() }
            if activity.kind == .timerFinished, activity.hasJustBegun(at: now) { celebrateEnd(of: activity) }
            if !isOpen, phase != .peek {
                announced = activity
                updateHover { $0.announce(at: $1) }
                // A short notice may have been there already, and then the phase does not change.
                onPlacementChange?()
            }
        }
        moveOutline()
        refreshTask?.cancel()
        guard let next = board.nextChange(after: now) else { return }
        refreshTask = Task { [weak self] in
            // The wall clock keeps counting while the Mac sleeps.
            try? await Task.sleep(for: .seconds(max(next.timeIntervalSinceNow, 0) + 0.05), clock: .continuous)
            guard !Task.isCancelled else { return }
            self?.refresh()
        }
    }

    /// Shows what was connected, unless the island already has something to say.
    func notify(_ notice: Activity, for duration: Double = HoverMachine.noticeDuration) {
        guard !isHidden, preferences.shows(ActivityGroup(notice.kind)) else { return }
        guard phase == .closed || (phase == .announcement && announced?.kind.isNotice == true) else { return }
        announced = notice
        updateHover { $0.announce(at: $1, for: duration) }
        // A screenshot has its own flash.
        guard notice.kind != .screenshotTaken else { return }
        shine(Glow(color: notice.kind.tint, strength: 0.3))
    }

    /// The color says what comes next: green for a break, orange for focus.
    private func celebrateEnd(of activity: Activity) {
        shine(Glow(color: activity.action == .startBreak ? .islandBreak : .islandTimer, strength: 0.42))
        if preferences.playsSound { playEndSound() }
    }

    func playEndSound() { NSSound(named: "Glass")?.play() }

    func shine(_ glow: Glow) {
        self.glow = glow
        glowTask?.cancel()
        glowTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Glow.duration + 0.2))
            guard !Task.isCancelled else { return }
            self?.glow = nil
        }
    }

    /// Waking up and setting the clock both move the wall time under a sleeping task.
    private func refreshAfterClockChanges() {
        let sources: [(NotificationCenter, Notification.Name)] = [
            (NSWorkspace.shared.notificationCenter, NSWorkspace.didWakeNotification),
            (.default, .NSSystemClockDidChange)
        ]
        for (center, name) in sources {
            clockTasks.append(Task { [weak self] in
                for await _ in center.notifications(named: name).map({ _ in () }) { self?.refresh() }
            })
        }
    }

    private func applyPreferences() {
        hover.hoverAction = preferences.hoverAction
        volumeKeys.isOn = preferences.showsVolume && preferences.hidesSystemVolume
        refresh()
        onPlacementChange?()
    }

    // MARK: Hiding

    func hide() {
        close()
        isHidden = true
        hideTask?.cancel()
        hideTask = Task { [weak self] in
            // The wall clock keeps counting while the Mac sleeps.
            try? await Task.sleep(for: .seconds(3600), clock: .continuous)
            guard !Task.isCancelled else { return }
            self?.isHidden = false
        }
    }

    func unhide() {
        hideTask?.cancel()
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
        guard let screen = activity?.kind.screen, pages.contains(screen) else { return .home }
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

    /// Something else decides from here, such as a click on a dot.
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

    func turnPage(_ turn: SwipeTracker.Turn) {
        guard showsPages, let next = page(turn) else { return }
        Haptics.turn()
        open(next)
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
            showLevel()
        }
    }

    /// Takes a volume key only if the change can be seen here. Otherwise macOS does it and shows it.
    private func press(_ key: VolumeKey, isFine: Bool) -> Bool {
        let showsSlider = screen == .controls || (screen == .home && preferences.home.shown.contains(.sound))
        guard !isHidden, isOnScreen(), phase != .receiving, !isOpen || showsSlider, audio.press(key, isFine: isFine) else { return false }
        if !isOpen { showLevel() }
        return true
    }

    private func showLevel() {
        showsLevel = true
        // Without a quick look there is no room for the volume, so the island makes some.
        // A key that is held keeps it.
        if phase == .closed || (phase == .announcement && announced == nil) {
            announced = nil
            updateHover { $0.announce(at: $1, for: HoverMachine.noticeDuration) }
        }
        levelTask?.cancel()
        levelTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled, let self else { return }
            showsLevel = false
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
        updateHover { $0.movePointer(to: pointer, at: $1) }
    }

    // MARK: Dropping files

    func beginDrop() {
        if phase != .receiving { shelf.clearReceipt() }
        updateHover { machine, _ in machine.beginDrop() }
    }

    func cancelDrop() {
        updateHover { $0.endDrop(accepted: false, at: $1) }
    }

    func drop(_ urls: [URL]) {
        shelf.add(urls)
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
        guard hover.phase != phase else { return }
        if isOpen, screen == .welcome { preferences.hasSeenWelcome = true }
        if hover.phase == .open, hover.closesOnExit {
            screen = choosePage(for: focus)
            page = screen
        }
        if hover.phase == .open { music.readPosition() }
        isTurningPage = false
        abandonSwipe()
        phase = hover.phase
        moveOutline()
        onPhaseChange?()
    }

    /// The pointer may rest without sending another event, so deadlines need their own wake-up.
    private func scheduleTick() {
        hoverTask?.cancel()
        guard let deadline = hover.nextDeadline else { return }
        hoverTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(deadline - ProcessInfo.processInfo.systemUptime, 0)))
            guard !Task.isCancelled else { return }
            self?.updateHover { $0.tick(at: max($1, deadline)) }
        }
    }

    private func moveOutline() {
        let layout = layout
        guard showsCover else {
            lastCover = nil
            motion.move(to: layout, cover: .stays)
            return
        }
        let isInBubble = phase == .closed && second?.kind == .music
        // Between the closed island and its bubble the cover would cross the text.
        let changesSides = lastCover?.phase == .closed && phase == .closed && lastCover?.isInBubble != isInBubble
        let isNew = lastCover == nil || changesSides
        lastCover = (phase, isInBubble)
        motion.move(to: layout, cover: isNew ? .appears : .travels)
    }
}
