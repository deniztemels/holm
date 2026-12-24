import AppKit
import IslandCore

/// Knows the disks that can be taken away, and ejects them. Never looks into them.
@Observable
final class DiskStore {
    private(set) var disks: [Disk] = []
    @ObservationIgnored var onNotice: ((Activity) -> Void)?
    @ObservationIgnored private var watch = DiskWatch()
    @ObservationIgnored private var ejecting: Set<URL> = []
    @ObservationIgnored private let isLive: Bool

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive else { return }
        for name in [NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification, NSWorkspace.didRenameVolumeNotification] {
            NSWorkspace.shared.notificationCenter.listen(for: name) { [weak self] in await self?.refresh() }
        }
        Task { await refresh() }
    }

    func eject(_ url: URL) {
        guard let disk = disks.first(where: { $0.url == url }), ejecting.insert(url).inserted else { return }
        Task {
            let slow = Schedule()
            slow.once(after: 0.4) { [weak self] in self?.onNotice?(disk.ejecting) }
            let isDone = await Self.eject(url)
            slow.cancel()
            ejecting.remove(url)
            await refresh()
            onNotice?(disk.ejected(isDone))
        }
    }

    private func refresh() async {
        let found = await Self.find()
        if found != disks { disks = found }
        if let disk = watch.news(in: found) { onNotice?(disk.connected) }
    }

    /// A slow disk may take its time to answer, so nobody waits for it on the main thread.
    @concurrent private nonisolated static func find() async -> [Disk] {
        let keys: Set<URLResourceKey> = [
            .volumeIsLocalKey, .volumeIsInternalKey, .volumeIsEjectableKey, .volumeIsRemovableKey, .volumeLocalizedNameKey, .volumeAvailableCapacityKey
        ]
        let volumes = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: Array(keys), options: .skipHiddenVolumes) ?? []
        return volumes.compactMap { url in
            guard let values = try? url.resourceValues(forKeys: keys), Disk.isRemovable(
                isLocal: values.volumeIsLocal ?? false, isInternal: values.volumeIsInternal ?? false,
                isEjectable: values.volumeIsEjectable ?? false, isRemovable: values.volumeIsRemovable ?? false
            ) else { return nil }
            return Disk(url: url, name: values.volumeLocalizedName ?? url.lastPathComponent, free: values.volumeAvailableCapacity.map(Int64.init))
        }
    }

    /// With all of its partitions. A disk that is in use stays.
    private nonisolated static func eject(_ url: URL) async -> Bool {
        do {
            try await FileManager.default.unmountVolume(at: url, options: [.allPartitionsAndEjectDisk, .withoutUI])
            return true
        } catch {
            return false
        }
    }

    #if DEBUG
    func show(_ disks: [Disk]) { self.disks = disks }
    #endif
}
