import AppKit
import IslandCore

/// Follows the downloads of all browsers. The folder tells when a file is complete, and browsers that report their progress
/// to the Finder report it here as well. Off until the user turns it on.
@Observable
final class DownloadStore {
    enum State { case off, on, blocked }

    private(set) var state = State.off
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored var onFinish: ((URL) -> Void)?
    @ObservationIgnored private let folder: URL
    @ObservationIgnored private var watch = DownloadWatch(names: [], at: .now)
    @ObservationIgnored private var monitor: FolderMonitor?
    @ObservationIgnored private var startTask: Task<Void, Never>?
    @ObservationIgnored private var subscriber: Any?
    @ObservationIgnored private var running: [(progress: Progress, start: Date)] = []
    @ObservationIgnored private var lastActivity: Activity?
    private let measurements = Schedule()
    private let secondLook = Schedule()

    /// Tests use a folder of their own.
    init(folder: URL = .downloadsDirectory) { self.folder = folder }

    /// macOS may ask for the folder here, so this only runs once the user turned it on.
    func start() {
        guard state != .on else { return }
        stop()
        startTask = Task {
            guard let (descriptor, names) = await FolderMonitor.open(folder) else {
                if !Task.isCancelled { state = .blocked }
                return
            }
            guard !Task.isCancelled else {
                close(descriptor)
                return
            }
            watch = DownloadWatch(names: names, at: .now)
            monitor = FolderMonitor(descriptor: descriptor) { [weak self] in self?.look() }
            subscribe()
            state = .on
        }
    }

    func stop() {
        startTask?.cancel()
        monitor?.stop()
        monitor = nil
        if let subscriber { Progress.removeSubscriber(subscriber) }
        subscriber = nil
        running = []
        secondLook.cancel()
        measure()
        state = .off
    }

    private func look() {
        guard state == .on, let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false)) else { return }
        for name in watch.finished(in: names, at: .now) { onFinish?(folder.appending(path: name)) }
        // The file may already be there, and then nothing changes in the folder anymore.
        if watch.isWaiting { secondLook.once(after: 1) { [weak self] in self?.look() } }
    }

    // MARK: Progress

    private func subscribe() {
        subscriber = Progress.addSubscriber(forFileURL: folder) { [weak self] progress in
            // In the order in which they come, on whatever thread that is.
            DispatchQueue.main.async { self?.add(progress) }
            return { DispatchQueue.main.async { self?.remove(progress) } }
        }
    }

    private func add(_ progress: Progress) {
        guard subscriber != nil else { return }
        running.append((progress, progress.isOld ? .distantPast : .now))
        measurements.every(1, tolerance: 0.2) { [weak self] in self?.measure() }
    }

    private func remove(_ progress: Progress) {
        running.removeAll { $0.progress === progress }
        measure()
    }

    private func measure() {
        if running.isEmpty { measurements.cancel() }
        let downloads = running.compactMap { progress, start -> DownloadProgress? in
            // Copies and archives report as well. The properties for this stay empty in a progress from another process,
            // and only the dictionary is filled, a moment after the progress itself arrived.
            let info = progress.userInfo
            guard info[.fileOperationKindKey] as? Progress.FileOperationKind == .downloading else { return nil }
            return DownloadProgress(
                name: (info[.fileURLKey] as? URL).flatMap { DownloadWatch.title(of: $0.lastPathComponent) } ?? "Download", start: start,
                done: progress.completedUnitCount, total: progress.totalUnitCount
            )
        }
        let activity = DownloadProgress.activity(for: downloads, at: .now)
        guard activity != lastActivity else { return }
        lastActivity = activity
        onChange?(activity.map { [$0] } ?? [])
    }
}
