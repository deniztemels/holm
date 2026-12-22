import Foundation
import IslandCore

/// Watches the folder that the Claude Code hook writes to. Only reports; it never answers for the user.
final class AgentStore {
    static let folder = URL.applicationSupportDirectory.appending(path: "Lately/agents", directoryHint: .isDirectory)

    var onChange: (([Activity]) -> Void)?
    private let folder: URL
    private var source: (any DispatchSourceFileSystemObject)?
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
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: .write, queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.scheduleRead() }
        }
        source.setCancelHandler { close(descriptor) }
        source.resume()
        self.source = source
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
        let files = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey], options: .skipsHiddenFiles
        )) ?? []
        let records = files.filter { $0.pathExtension == "json" }.prefix(50).compactMap { file -> AgentRecord? in
            guard let values = try? file.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
                  values.isRegularFile == true, (values.fileSize ?? .max) <= AgentRecord.maximumSize,
                  let data = try? Data(contentsOf: file) else { return nil }
            return AgentRecord(session: file.deletingPathExtension().lastPathComponent, data: data)
        }
        onChange?(records.map(\.activity))
    }
}
