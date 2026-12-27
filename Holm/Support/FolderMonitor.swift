import Foundation

/// Calls back when something in a folder changes. The kernel reports it, so waiting costs nothing.
final class FolderMonitor {
    private let source: any DispatchSourceFileSystemObject

    /// Takes over a descriptor from `open(path, O_EVTONLY)` and closes it in the end.
    init(descriptor: Int32, onChange: @escaping () -> Void) {
        source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: .write, queue: .main)
        source.setEventHandler { MainActor.assumeIsolated(onChange) }
        source.setCancelHandler { close(descriptor) }
        source.resume()
    }

    func stop() { source.cancel() }

    /// Opens a folder and follows it. Returns nothing if that is not possible, or if nobody waits for it anymore.
    static func follow(_ folder: URL, onChange: @escaping () -> Void) async -> (monitor: FolderMonitor, names: [String])? {
        guard let (descriptor, names) = await open(folder) else { return nil }
        guard !Task.isCancelled else {
            close(descriptor)
            return nil
        }
        return (FolderMonitor(descriptor: descriptor, onChange: onChange), names)
    }

    /// macOS may ask the user first, and opening waits for the answer.
    /// Returns nothing for a folder that cannot be read. It must not look empty, or all of its files would be new once it opens.
    @concurrent private nonisolated static func open(_ folder: URL) async -> (descriptor: Int32, names: [String])? {
        let path = folder.path(percentEncoded: false)
        let descriptor = Darwin.open(path, O_EVTONLY)
        guard descriptor >= 0 else { return nil }
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: path) else {
            close(descriptor)
            return nil
        }
        return (descriptor, names)
    }
}
