import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = IslandModel()
    private var island: IslandController?
    private var statusMenu: StatusMenuController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if let folder = SnapshotRenderer.outputFolder {
            Task { await SnapshotRenderer.run(in: folder) }
            return
        }
        #endif
        island = IslandController(model: model)
        statusMenu = StatusMenuController(model: model)
        island?.show()
    }
}
