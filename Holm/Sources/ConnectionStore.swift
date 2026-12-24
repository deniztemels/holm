import AppKit
import IslandCore
import Network

/// Hears from macOS whether there is a way to the internet. Sends nothing itself.
final class ConnectionStore {
    var onNotice: ((Activity) -> Void)?
    private var watch = ConnectionWatch()
    private var monitor: NWPathMonitor?
    private let deadline = Schedule()
    private let isLive: Bool

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive, monitor == nil else { return }
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let isOnline = path.status == .satisfied
            Task { @MainActor in self?.update(isOnline) }
        }
        monitor.start(queue: .main)
        self.monitor = monitor
        NSWorkspace.shared.notificationCenter.listen(for: NSWorkspace.didWakeNotification) { [weak self] in
            self?.watch.wake(at: .now)
            self?.plan()
        }
    }

    private func update(_ isOnline: Bool) {
        if let notice = watch.update(isOnline: isOnline, at: .now) { onNotice?(notice) }
        plan()
    }

    private func plan() {
        guard let date = watch.deadline else { return deadline.cancel() }
        deadline.once(after: max(date.timeIntervalSinceNow, 0) + 0.05) { [weak self] in
            guard let self, let notice = watch.check(at: .now) else { return }
            onNotice?(notice)
        }
    }
}
