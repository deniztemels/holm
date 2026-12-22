import AppKit
import IslandCore

@Observable
final class MusicStore {
    private(set) var state: PlayerState? {
        didSet {
            guard state != oldValue else { return }
            onChange?(state?.activities ?? [])
            if state?.title != oldValue?.title || state?.artist != oldValue?.artist { loadArtwork() }
        }
    }
    private(set) var artwork: NSImage?
    /// The user turned the Automation permission down, so the buttons cannot work.
    private(set) var isBlocked = false
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored private var tasks: [Task<Void, Never>] = []
    @ObservationIgnored private var artworkTask: Task<Void, Never>?
    @ObservationIgnored private var isSending = false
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
        Task {
            let failure = await PlayerRemote.send(command, to: player)
            isSending = false
            isBlocked = failure == .notAllowed
            if failure == .notRunning { state = nil }
            if failure == nil, artwork == nil { loadArtwork() }
        }
    }

    private func loadArtwork() {
        artworkTask?.cancel()
        artwork = nil
        guard isLive, let player = state?.player else { return }
        artworkTask = Task { [weak self] in
            let data = await PlayerRemote.artwork(of: player)
            guard !Task.isCancelled, let data, let image = NSImage(data: data) else { return }
            self?.artwork = image
        }
    }

    #if DEBUG
    func show(_ state: PlayerState?, isBlocked: Bool = false) {
        self.state = state
        self.isBlocked = isBlocked
    }
    #endif
}
