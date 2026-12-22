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
            onChange?(state?.activities ?? [])
            progress = TrackProgress.next(after: progress, from: oldValue, to: state, at: .now)
            guard let state else {
                artworkTask?.cancel()
                cover = nil
                return
            }
            if oldValue?.isSameTrack(as: state) != true {
                loadCover()
                if state.position == nil { readPosition() }
            }
        }
    }
    /// Stays on the previous track until the next cover is there.
    private(set) var cover: Cover? {
        didSet { if cover?.image !== oldValue?.image { tint = cover?.image?.accent } }
    }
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

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    /// Players only speak when something changes. Music that already plays shows up with the next change.
    func start() {
        guard isLive else { return }
        for player in MusicPlayer.allCases {
            let messages = DistributedNotificationCenter.default()
                .notifications(named: Notification.Name(player.notificationName))
                .map { PlayerState(player: player, userInfo: $0.userInfo ?? [:]) }
            tasks.append(Task { [weak self] in
                for await update in messages {
                    guard let self else { return }
                    state = PlayerState.next(after: state, player: player, update: update)
                }
            })
        }
        let quits = NSWorkspace.shared.notificationCenter
            .notifications(named: NSWorkspace.didTerminateApplicationNotification)
            .map { ($0.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier }
        tasks.append(Task { [weak self] in
            for await identifier in quits where identifier == self?.state?.player.rawValue && identifier != nil {
                self?.state = nil
            }
        })
    }

    /// Only called from a button. The first call makes macOS ask for permission.
    func send(_ command: PlayerRemote.Command) {
        guard isLive, !isSending, let player = state?.player else { return }
        isSending = true
        isGoingBack = command == .previous
        Task {
            let failure = await PlayerRemote.send(command, to: player)
            isSending = false
            isBlocked = failure == .notAllowed
            if failure == .notRunning { state = nil }
            guard failure == nil else { return }
            // The first answer may only now come with the permission to read more.
            if cover?.image == nil { loadCover() }
            if progress == nil { readPosition() }
        }
    }

    func seek(to position: Double) {
        guard progress != nil else { return }
        progress?.move(to: position, at: .now)
        send(.seek(position))
    }

    /// Someone may have moved the position in the player itself, which not every player announces.
    func readPosition() {
        guard isLive, let state else { return }
        Task {
            guard let position = await PlayerRemote.position(of: state.player), let duration = state.duration,
                  let current = self.state, current.isSameTrack(as: state) else { return }
            progress = TrackProgress(position: position, duration: duration, isPlaying: current.isPlaying, at: .now)
        }
    }

    func openPlayer() {
        guard isLive, let player = state?.player else { return }
        NSRunningApplication.runningApplications(withBundleIdentifier: player.rawValue).first?.activate()
    }

    private func loadCover() {
        artworkTask?.cancel()
        guard isLive, let state else { return }
        artworkTask = Task { [weak self] in
            let data = await PlayerRemote.artwork(of: state.player)
            guard !Task.isCancelled, let self else { return }
            cover = Cover(track: "\(state.title)\n\(state.artist)", image: data.flatMap { NSImage(data: $0) }, isBackward: isGoingBack)
            isGoingBack = false
        }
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
