import AppKit
import IslandCore

@Observable
final class MusicStore {
    private(set) var state: PlayerState? {
        didSet {
            guard state != oldValue else { return }
            if state?.app != oldValue?.app { sourceIcon = state.flatMap { Self.icon(of: $0.app) } }
            onChange?(state?.activities ?? [])
            progress = TrackProgress.next(after: progress, from: oldValue, to: state, at: .now)
            guard let state else {
                artworkTask?.cancel()
                cover = nil
                return
            }
            if oldValue?.isSameTrack(as: state) != true {
                checkNextSong(against: state, after: oldValue)
                waiting = []
                toldModes = nil
                // The next song may be liked or not, and another player has modes of its own.
                modes = oldValue?.app == state.app ? PlayerModes(isShuffling: modes.isShuffling, repeats: modes.repeats) : PlayerModes()
                readModes()
                if state.player != nil { system.look() }
                loadCover()
                if state.position == nil { readPosition() }
            }
        }
    }
    /// Stays on the previous track until the next cover is there.
    private(set) var cover: Cover? {
        didSet {
            if cover?.image !== oldValue?.image { tint = cover?.image?.accent }
            // Once for every track, as soon as its picture is there. The first one is no change.
            if let cover, let tint, cover.track != shownTrack {
                if shownTrack != nil, state?.isPlaying == true { onNewCover?(tint) }
                shownTrack = cover.track
            }
        }
    }
    /// Icon of the app that plays.
    private(set) var sourceIcon: NSImage?
    @ObservationIgnored var onNewCover: ((NSColor) -> Void)?
    @ObservationIgnored private var shownTrack: String?
    /// The main color of the cover, bright enough for a black island.
    private(set) var tint: NSColor?
    /// Unknown until the player has said it.
    private(set) var progress: TrackProgress? {
        didSet { if progress != oldValue { onProgress?() } }
    }
    /// Shuffle, repeat and the heart, as far as the player tells.
    private(set) var modes = PlayerModes()
    /// The title of the next song, if it is certain.
    private(set) var nextSong: String?
    /// The user turned the Automation permission down, so the buttons cannot work.
    private(set) var isBlocked = false
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    /// Another song, another position, or it rests.
    @ObservationIgnored var onProgress: (() -> Void)?
    @ObservationIgnored private var artworkTask: Task<Void, Never>?
    @ObservationIgnored private var isSending = false
    /// Chosen while another command was still on its way. Only the last place counts.
    @ObservationIgnored private var nextSeek: (position: Double, state: PlayerState)?
    /// Shuffle, repeat or the heart, pressed while another command was still on its way.
    @ObservationIgnored private var waiting: [PlayerRemote.Command] = []
    /// What the player last said, in case it does not take what was pressed since.
    @ObservationIgnored private var toldModes: PlayerModes?
    private let checking = Schedule()
    @ObservationIgnored private var isGoingBack = false
    /// Something else came than the playlist said, such as a song from the queue, which Music does not tell about.
    @ObservationIgnored private var hasSurprised = false
    @ObservationIgnored private let isLive: Bool
    @ObservationIgnored private let system = SystemPlayer()
    @ObservationIgnored private var sources = PlayerSources()
    /// The last picture from macOS. Kept while another player is on screen.
    @ObservationIgnored private var systemArtwork: (title: String, data: Data?)?

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    /// Players only speak when something changes. What already plays is known from macOS.
    func start() {
        guard isLive else { return }
        for player in MusicPlayer.allCases {
            let messages = DistributedNotificationCenter.default()
                .notifications(named: Notification.Name(player.notificationName))
                .map { PlayerState(player: player, userInfo: $0.userInfo ?? [:]) }
            Task { [weak self] in
                for await update in messages {
                    guard let self else { return }
                    sources.report(from: player.rawValue, update, progress: progress, at: .now)
                    state = sources.current
                }
            }
        }
        let updates = system.updates()
        Task { [weak self] in
            for await update in updates { self?.receive(update) }
        }
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.listen(for: NSWorkspace.screensDidSleepNotification) { [weak self] in self?.system.rest() }
        workspace.listen(for: NSWorkspace.screensDidWakeNotification) { [weak self] in self?.system.look() }
        let quits = workspace.notifications(named: NSWorkspace.didTerminateApplicationNotification)
            .map { ($0.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier }
        Task { [weak self] in
            for await identifier in quits {
                if let identifier { self?.quit(identifier) }
            }
        }
    }

    private func receive(_ update: SystemPlayback) {
        switch update {
        case .playing(let playing):
            sources.reportSystem(playing, progress: progress, at: .now)
            state = sources.current
            // The words of the song and the bar go along.
            if let playing, playing.player != nil, let state, let moved = progress?.corrected(by: playing, current: state, at: .now) { progress = moved }
        case .artwork(let title, let data):
            systemArtwork = (title, data)
            if let state, state.title == title, state.player == nil || cover?.image == nil || cover?.track != trackName(state) { loadCover() }
        }
    }

    private func quit(_ app: String) {
        sources.quit(app, progress: progress, at: .now)
        state = sources.current
    }

    /// What to call the app that plays.
    var playerName: String {
        guard let state else { return "" }
        return state.player?.name
            ?? NSRunningApplication.runningApplications(withBundleIdentifier: state.app).first?.localizedName
            ?? "Player"
    }

    /// Only called from a button. For Spotify and Music the first call makes macOS ask for permission.
    func send(_ command: PlayerRemote.Command) {
        guard isLive, !isSending, let state else { return }
        guard let player = state.player else {
            isGoingBack = command == .previous
            system.send(command, to: state.app)
            return
        }
        isSending = true
        isGoingBack = command == .previous
        Task {
            let failure = await PlayerRemote.send(command, to: player)
            isSending = false
            isBlocked = failure == .notAllowed
            if failure == .notRunning { quit(player.rawValue) }
            let seek = nextSeek
            nextSeek = nil
            guard failure == nil else {
                // The buttons show again what is true.
                waiting = []
                if let toldModes { modes = toldModes }
                toldModes = nil
                return readModes()
            }
            if let seek, self.state?.isSameTrack(as: seek.state) == true { return send(.seek(seek.position)) }
            if !waiting.isEmpty { return send(waiting.removeFirst()) }
            toldModes = nil
            // The first answer may only now come with the permission to read more.
            if cover?.image == nil { loadCover() }
            if progress == nil { readPosition() }
            readModes()
        }
    }

    /// By itself, so it must never open a dialog. Without the permission macOS passes the command on.
    func pause() async {
        guard let state, state.isPlaying else { return }
        guard isLive else {
            var paused = state
            paused.isPlaying = false
            self.state = paused
            return
        }
        if let player = state.player, await PlayerRemote.permission(for: player) == .allowed,
           await PlayerRemote.send(.pause, to: player) == nil { return }
        system.send(.pause, to: state.app)
    }

    var canSkip: Bool { state.map { $0.isPlaying && $0.canSkip } ?? false }

    /// From a swipe.
    func skip(_ turn: SwipeTracker.Turn) { sendQuietly(turn == .next ? .next : .previous) }

    /// Where a dialog must never open. Without the permission macOS passes the command on.
    func sendQuietly(_ command: PlayerRemote.Command) {
        guard isLive, let state else { return }
        guard let player = state.player else {
            send(command)
            return
        }
        Task {
            if await PlayerRemote.permission(for: player) == .allowed {
                send(command)
            } else {
                isGoingBack = command == .previous
                system.send(command, to: state.app)
            }
        }
    }

    func seek(to position: Double) {
        guard progress != nil, let state else { return }
        progress?.seek(to: position, at: .now)
        if isSending { nextSeek = (position, state) } else { send(.seek(position)) }
        // Whatever the player did with it, from then on its own word counts.
        checking.once(after: 2.2) { [weak self] in self?.readPosition() }
    }

    // MARK: Modes

    func toggleShuffle() {
        guard let isOn = modes.isShuffling else { return }
        change(with: .shuffle(!isOn)) { $0.isShuffling = !isOn }
    }

    func setRepeat(_ mode: PlayerModes.Repeat) {
        guard modes.repeats != nil else { return }
        change(with: .repeats(mode)) { $0.repeats = mode }
    }

    func toggleFavorite() {
        guard let isOn = modes.isFavorite else { return }
        change(with: .favorite(!isOn)) { $0.isFavorite = !isOn }
    }

    /// Shows at once what was pressed. The player hears of it now or right after the command before.
    private func change(with command: PlayerRemote.Command, _ change: (inout PlayerModes) -> Void) {
        if toldModes == nil { toldModes = modes }
        change(&modes)
        if isSending { waiting.append(command) } else { send(command) }
    }

    /// A song that ended by itself has to be followed by the one that was announced. Otherwise there are no more announcements.
    private func checkNextSong(against new: PlayerState, after old: PlayerState?) {
        if let nextSong, let old, old.app == new.app, !isGoingBack, let progress, progress.duration - progress.position(at: .now) < 3, new.title != nextSong {
            hasSurprised = true
        }
        nextSong = nil
    }

    /// Players do not say when these change, so they are asked with every song, every look and after every command.
    func readModes() {
        guard isLive, let state, let player = state.player else { return }
        Task {
            guard let found = await PlayerRemote.modes(of: player), let current = self.state, current.isSameTrack(as: state), !isSending else { return }
            if found != modes { modes = found }
            let next = found.keepsOrder && !hasSurprised ? await PlayerRemote.nextSong(of: player) : nil
            if self.state?.isSameTrack(as: state) == true, next != nextSong { nextSong = next }
        }
    }

    /// Someone may have moved the position in the player itself, which not every player announces.
    func readPosition() {
        Task { await refreshPosition() }
    }

    func refreshPosition() async {
        guard isLive, let state else { return }
        guard let player = state.player, let position = await PlayerRemote.position(of: player) else {
            // Nobody but macOS knows it, and its helper rests while the screen is dark.
            return system.look()
        }
        guard let duration = state.duration, let current = self.state, current.isSameTrack(as: state),
              progress?.isAhead(of: position, at: .now) != true else { return }
        progress = TrackProgress(position: position, duration: duration, isPlaying: current.isPlaying, at: .now)
    }

    private static func icon(of app: String) -> NSImage? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: app).map { NSWorkspace.shared.icon(forFile: $0.path(percentEncoded: false)) }
    }

    func openPlayer() {
        guard isLive, let state else { return }
        NSRunningApplication.runningApplications(withBundleIdentifier: state.app).first?.activate()
    }

    private func loadCover() {
        artworkTask?.cancel()
        guard isLive, let state else { return }
        guard let player = state.player else {
            // The picture follows in a message of its own.
            if let systemArtwork, systemArtwork.title == state.title { show(systemArtwork.data, for: state) }
            return
        }
        artworkTask = Task { [weak self] in
            var data = await PlayerRemote.artwork(of: player)
            guard !Task.isCancelled, let self else { return }
            // Without the permission macOS still has the picture, a moment after the title.
            if data == nil, systemArtwork?.title != state.title { try? await Task.sleep(for: .seconds(2.5)) }
            guard !Task.isCancelled else { return }
            if data == nil, let systemArtwork, systemArtwork.title == state.title { data = systemArtwork.data }
            show(data, for: state)
        }
    }

    private func trackName(_ state: PlayerState) -> String { "\(state.title)\n\(state.artist)" }

    private func show(_ artwork: Data?, for state: PlayerState) {
        cover = Cover(track: trackName(state), image: artwork.flatMap { NSImage(data: $0) }, isBackward: isGoingBack)
        isGoingBack = false
    }

    #if DEBUG
    func show(_ state: PlayerState?, image: NSImage? = nil, isBlocked: Bool = false, modes: PlayerModes = PlayerModes(), nextSong: String? = nil) {
        self.state = state
        self.nextSong = nextSong
        self.modes = modes
        self.isBlocked = isBlocked
        cover = state.map { Cover(track: $0.title, image: image) }
    }
    #endif
}
