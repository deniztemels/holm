import AppKit
import IslandCore

/// The cover of one track. A track without a picture still has one, so a change can be seen.
struct Cover: Equatable {
    var track: String
    var image: NSImage?
    /// The user went back, so the cover turns the other way.
    var isBackward = false
}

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
    private(set) var progress: TrackProgress?
    /// The user turned the Automation permission down, so the buttons cannot work.
    private(set) var isBlocked = false
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored private var tasks: [Task<Void, Never>] = []
    @ObservationIgnored private var artworkTask: Task<Void, Never>?
    @ObservationIgnored private var isSending = false
    @ObservationIgnored private var isGoingBack = false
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
            tasks.append(Task { [weak self] in
                for await update in messages {
                    guard let self else { return }
                    sources.report(from: player.rawValue, update, progress: progress, at: .now)
                    state = sources.current
                }
            })
        }
        let updates = system.updates()
        tasks.append(Task { [weak self] in
            for await update in updates { self?.receive(update) }
        })
        let workspace = NSWorkspace.shared.notificationCenter
        tasks.append(Task { [weak self] in
            for await _ in workspace.notifications(named: NSWorkspace.screensDidSleepNotification).map({ _ in () }) { self?.system.rest() }
        })
        tasks.append(Task { [weak self] in
            for await _ in workspace.notifications(named: NSWorkspace.screensDidWakeNotification).map({ _ in () }) { self?.system.look() }
        })
        let quits = NSWorkspace.shared.notificationCenter
            .notifications(named: NSWorkspace.didTerminateApplicationNotification)
            .map { ($0.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier }
        tasks.append(Task { [weak self] in
            for await identifier in quits {
                guard let self else { return }
                if let identifier { quit(identifier) }
            }
        })
    }

    private func receive(_ update: SystemPlayback) {
        switch update {
        case .playing(let playing):
            sources.reportSystem(playing, progress: progress, at: .now)
            state = sources.current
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
            guard failure == nil else { return }
            // The first answer may only now come with the permission to read more.
            if cover?.image == nil { loadCover() }
            if progress == nil { readPosition() }
        }
    }

    var canSkip: Bool { state.map { $0.isPlaying && $0.canSkip } ?? false }

    /// From a swipe, which must never open a dialog. Without the permission macOS passes the command on.
    func skip(_ turn: SwipeTracker.Turn) {
        guard isLive, let state else { return }
        let command: PlayerRemote.Command = turn == .next ? .next : .previous
        guard let player = state.player else {
            send(command)
            return
        }
        Task {
            if await PlayerRemote.permission(for: player) == .allowed {
                send(command)
            } else {
                isGoingBack = turn == .previous
                system.send(command, to: state.app)
            }
        }
    }

    func seek(to position: Double) {
        guard progress != nil else { return }
        progress?.move(to: position, at: .now)
        send(.seek(position))
    }

    /// Someone may have moved the position in the player itself, which not every player announces.
    func readPosition() {
        guard isLive, let state, let player = state.player else { return }
        Task {
            guard let position = await PlayerRemote.position(of: player), let duration = state.duration,
                  let current = self.state, current.isSameTrack(as: state) else { return }
            progress = TrackProgress(position: position, duration: duration, isPlaying: current.isPlaying, at: .now)
        }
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
    func show(_ state: PlayerState?, image: NSImage? = nil, isBlocked: Bool = false) {
        self.state = state
        self.isBlocked = isBlocked
        cover = state.map { Cover(track: $0.title, image: image) }
    }
    #endif
}

private extension NSImage {
    /// The average color, lifted so that it stays visible on black.
    var accent: NSColor? {
        guard let image = cgImage(forProposedRect: nil, context: nil, hints: nil), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        let isDrawn = pixel.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return true
        }
        guard isDrawn else { return nil }
        let color = NSColor(srgbRed: Double(pixel[0]) / 255, green: Double(pixel[1]) / 255, blue: Double(pixel[2]) / 255, alpha: 1)
        let saturation = color.saturationComponent
        return NSColor(
            hue: color.hueComponent, saturation: saturation < 0.08 ? saturation : min(max(saturation * 1.3, 0.35), 0.75),
            brightness: max(color.brightnessComponent, 0.9), alpha: 1
        )
    }
}
