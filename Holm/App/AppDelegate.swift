import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Created at launch, so a snapshot run never touches the real sources.
    private lazy var model = IslandModel()
    private var island: IslandController?
    private var statusMenu: StatusMenuController?
    private lazy var lockScreenPlayer = LockScreenPlayer(model: model)
    private lazy var settings = SettingsWindow(model: model)
    #if DEBUG
    private var gallery: AnimationGallery?
    #endif

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if let folder = SnapshotRenderer.outputFolder {
            Task { await SnapshotRenderer.run(in: folder) }
            return
        }
        if AnimationGallery.isWanted {
            if let folder = AnimationGallery.filmFolder {
                Task { await AnimationGallery.film(in: folder) }
                return
            }
            gallery = AnimationGallery()
            gallery?.show()
            return
        }
        #endif
        island = IslandController(model: model)
        statusMenu = StatusMenuController(model: model)
        model.onOpenSettings = { [weak self] in self?.settings.show() }
        model.onLockChange = { [weak self] in self?.lockScreenPlayer.lockChanged($0) }
        island?.show()
        model.welcome()
    }

    /// The volume must not stay down if Holm quits while the music gets quieter.
    func applicationWillTerminate(_ notification: Notification) {
        if island != nil { model.sleepTimer.stop() }
    }

    func openSettings() {
        // Without an island there is only the made-up one, and the real sources stay untouched.
        guard island != nil else { return }
        model.openSettings()
    }
}
