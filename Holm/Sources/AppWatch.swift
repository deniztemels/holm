import AppKit
import IslandCore

/// Knows which app is in front, hears when that changes, and can bring one back. macOS asks no permission for any of it.
final class AppWatch {
    var onFront: (() -> Void)?
    var onQuit: ((_ id: String) -> Void)?
    /// Stands for the real one where nothing is live.
    var sample: Stay.App?
    var sampleClosed: Set<String> = []
    var sampleOpen: [Stay.App] = []
    /// The ones that were in front lately, the last one first.
    private var recent: [String] = []
    private let isLive: Bool

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive else { return }
        let center = NSWorkspace.shared.notificationCenter
        center.listen(for: NSWorkspace.didActivateApplicationNotification) { [weak self] in
            self?.noteFront()
            self?.onFront?()
        }
        noteFront()
        let quits = center.notifications(named: NSWorkspace.didTerminateApplicationNotification)
            .compactMap { ($0.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier }
        Task { [weak self] in for await id in quits { self?.onQuit?(id) } }
    }

    /// Nothing while Holm itself is in front, such as with its settings.
    var front: Stay.App? {
        guard isLive else { return sample }
        guard let app = NSWorkspace.shared.frontmostApplication, app != .current, let id = app.bundleIdentifier else { return nil }
        return Stay.App(id: id, name: app.localizedName ?? id, isRegular: app.activationPolicy == .regular)
    }

    private func noteFront() {
        guard let front, front.isRegular else { return }
        recent = [front.id] + recent.filter { $0 != front.id }
    }

    /// Everything with windows. What was used lately comes first, because it is what somebody works with.
    var open: [Stay.App] {
        guard isLive else { return sampleOpen }
        var names: [String: String] = [:]
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular && app != .current {
            if let id = app.bundleIdentifier { names[id] = app.localizedName ?? id }
        }
        let others = names.keys.filter { !recent.contains($0) }.sorted { (names[$0] ?? "").localizedStandardCompare(names[$1] ?? "") == .orderedAscending }
        return (recent + others).compactMap { id in names[id].map { Stay.App(id: id, name: $0) } }
    }

    func isOpen(_ app: Stay.App) -> Bool { isLive ? Self.running(app) != nil : !sampleClosed.contains(app.id) }

    /// An app that has quit is not opened again.
    func bringBack(_ app: Stay.App) {
        guard isLive else { return sample = app }
        guard let running = Self.running(app), let url = running.bundleURL else { return }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        configuration.addsToRecentItems = false
        // Since macOS 14 an app in the background may only ask for another one to be activated. Opening it again always counts.
        NSWorkspace.shared.openApplication(at: url, configuration: configuration)
    }

    private static func running(_ app: Stay.App) -> NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: app.id).first { !$0.isTerminated }
    }
}
