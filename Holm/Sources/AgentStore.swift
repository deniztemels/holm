import Foundation
import IslandCore

/// Watches the folder that the Claude Code hook writes to. Only reports; it never answers for the user.
final class AgentStore {
    static let folder = URL.applicationSupportDirectory.appending(path: "Holm/agents", directoryHint: .isDirectory)

    /// A session that was killed never removes its file. No record is believed for this long.
    private static let lifetime: TimeInterval = 24 * 3600

    var onChange: (([Activity]) -> Void)?
    private let folder: URL
    private var monitor: FolderMonitor?
    private var pendingRead: Task<Void, Never>?

    init(folder: URL = AgentStore.folder) {
        self.folder = folder
    }

    func start() {
        // The folder has to exist before it can be watched.
        try? FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]
        )
        let descriptor = open(folder.path(percentEncoded: false), O_EVTONLY)
        guard descriptor >= 0 else { return }
        monitor = FolderMonitor(descriptor: descriptor) { [weak self] in self?.scheduleRead() }
        read()
    }

    /// Several tools can finish at once. One look at the folder is enough for all of them.
    private func scheduleRead() {
        guard pendingRead == nil else { return }
        pendingRead = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(150))
            self?.pendingRead = nil
            self?.read()
        }
    }

    private func read() {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .isRegularFileKey, .contentModificationDateKey]
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles)) ?? []
        var found: [(file: URL, size: Int, date: Date)] = []
        for file in files where file.pathExtension == "json" {
            guard let values = try? file.resourceValues(forKeys: keys), values.isRegularFile == true, let date = values.contentModificationDate else { continue }
            if date.timeIntervalSinceNow < -Self.lifetime {
                try? FileManager.default.removeItem(at: file)
            } else {
                found.append((file, values.fileSize ?? .max, date))
            }
        }
        // The newest ones, or a session that works could be missing among many that were killed.
        let records = found.sorted { $0.date > $1.date }.prefix(50).compactMap { file, size, _ -> AgentRecord? in
            guard size <= AgentRecord.maximumSize, let data = try? Data(contentsOf: file) else { return nil }
            return AgentRecord(session: file.deletingPathExtension().lastPathComponent, data: data)
        }
        onChange?(records.map(\.activity))
    }
}
