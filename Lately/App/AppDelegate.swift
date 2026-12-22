import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = IslandModel()
    private var island: IslandController?
    private var statusMenu: StatusMenuController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        island = IslandController(model: model)
        statusMenu = StatusMenuController(model: model)
        island?.show()
    }
}
