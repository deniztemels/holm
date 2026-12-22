import AppKit
import IslandCore

/// Notices new screenshots in the folder macOS saves them to. The kernel reports changes, so waiting costs nothing.
@Observable
final class ScreenshotStore {
    enum State { case off, on, blocked }

    private(set) var state = State.off
    @ObservationIgnored var onNew: ((URL) -> Void)?
    /// Replaces the folder of macOS in tests.
    @ObservationIgnored private let fixedFolder: URL?
    @ObservationIgnored private var folder: URL?
    @ObservationIgnored private var watch = FolderWatch(names: [])
    @ObservationIgnored private var source: (any DispatchSourceFileSystemObject)?
    @ObservationIgnored private var startTask: Task<Void, Never>?

    init(folder: URL? = nil) { fixedFolder = folder }

    /// macOS may ask for the folder here, so this only runs once the user turned it on.
    func start() {
        let folder = fixedFolder ?? Self.currentFolder
        guard folder != self.folder || state != .on else { return }
        stop()
        self.folder = folder
        startTask = Task {
            // Opening waits for the answer to that question.
            let path = folder.path(percentEncoded: false)
            let (descriptor, names) = await Task.detached { () -> (Int32, [String]?) in
                (open(path, O_EVTONLY), try? FileManager.default.contentsOfDirectory(atPath: path))
            }.value
            guard !Task.isCancelled else {
                if descriptor >= 0 { close(descriptor) }
                return
            }
            // A folder that cannot be read must not look empty. All of its files would be new once it opens.
            guard descriptor >= 0, let names else {
                if descriptor >= 0 { close(descriptor) }
                state = .blocked
                return
            }
            watch = FolderWatch(names: names)
            let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: .write, queue: .main)
            source.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.look() } }
            source.setCancelHandler { close(descriptor) }
            source.resume()
            self.source = source
            state = .on
        }
    }

    /// The user may have changed the answer of macOS, or the folder, in the meantime.
    func checkAgain() {
        if state != .off { start() }
    }

    func stop() {
        startTask?.cancel()
        source?.cancel()
        source = nil
        folder = nil
        state = .off
    }

    private func look() {
        guard let folder, let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false)) else { return }
        for name in watch.added(in: names) {
            let url = folder.appending(path: name, directoryHint: .notDirectory)
            Task { if await Self.isScreenshot(url) { onNew?(url) } }
        }
    }

    /// The name depends on the language of the Mac, but the mark does not. It may be written a moment after the file.
    private static func isScreenshot(_ url: URL) async -> Bool {
        for _ in 0..<4 {
            if getxattr(url.path(percentEncoded: false), "com.apple.metadata:kMDItemIsScreenCapture", nil, 0, 0, 0) > 0 { return true }
            try? await Task.sleep(for: .seconds(0.3))
        }
        return false
    }

    private static var currentFolder: URL {
        let chosen = CFPreferencesCopyAppValue("location" as CFString, "com.apple.screencapture" as CFString) as? String
        return URL(filePath: ((chosen ?? "~/Desktop") as NSString).expandingTildeInPath, directoryHint: .isDirectory).standardizedFileURL
    }
}
