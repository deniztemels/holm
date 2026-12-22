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
}
