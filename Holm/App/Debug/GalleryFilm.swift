#if DEBUG
import ScreenCaptureKit
import SwiftUI

/// `-film <folder>` plays the whole gallery in windows that nobody sees and puts every animation on a sheet.
/// `-only "Plugged in,Low battery"` limits it, `-step 0.1` looks more often, `-scale 2` closer.
extension AnimationGallery {
    static var filmFolder: URL? { UserDefaults.standard.string(forKey: "film").map { URL(filePath: $0) } }

    static func film(in folder: URL) async {
        let only = UserDefaults.standard.string(forKey: "only")?.split(separator: ",").map(String.init)
        var waiting = GalleryAnimation.all.filter { only?.contains($0.name) ?? true }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // A few at a time, because each of them has to run at full speed.
        let runs = (0..<6).map { _ in
            Task {
                while !waiting.isEmpty {
                    let animation = waiting.removeFirst()
                    do { try await film(animation, in: folder) } catch { print("\(animation.name) failed: \(error)") }
                }
            }
        }
        for run in runs { await run.value }
        do { try await photographWindow(in: folder) } catch { print("window failed: \(error)") }
        NSApp.terminate(nil)
    }

    /// The gallery as it opens, in the middle of its first animation.
    private static func photographWindow(in folder: URL) async throws {
        let gallery = AnimationGallery(), window = gallery.makeWindow()
        hide(window)
        gallery.play(gallery.current)
        try await Task.sleep(for: .seconds(2.6))
        let configuration = SCStreamConfiguration()
        configuration.width = Int(window.frame.width)
        configuration.height = Int(window.frame.height)
        let picture = try await SCScreenshotManager.captureImage(contentFilter: filter(for: window), configuration: configuration)
        try SnapshotRenderer.write(picture, "window", folder)
    }

    /// Below the picture of the desktop, where nobody sees it. A window beside the screen cannot be filmed.
    private static func hide(_ window: NSWindow) {
        window.level = NSWindow.Level(Int(CGWindowLevelForKey(.desktopWindow)) - 1)
        window.setFrameOrigin(NSScreen.screens.first?.visibleFrame.origin ?? .zero)
        window.orderBack(nil)
    }

    private static func filter(for window: NSWindow) async throws -> SCContentFilter {
        guard let target = try await SCShareableContent.currentProcess.windows.first(where: { $0.windowID == CGWindowID(window.windowNumber) }) else {
            throw CocoaError(.featureUnsupported)
        }
        return SCContentFilter(desktopIndependentWindow: target)
    }

    private static func film(_ animation: GalleryAnimation, in folder: URL) async throws {
        let model = makeModel(), size = GalleryView.stage
        let window = NSPanel(contentRect: CGRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.contentView = NSHostingView(rootView: GalleryStageContent(model: model, backdrop: .poster, round: 0))
        window.appearance = NSAppearance(named: .darkAqua)
        window.hidesOnDeactivate = false
        window.ignoresMouseEvents = true
        hide(window)
        defer { window.close() }
        window.isReleasedWhenClosed = false
        try await Task.sleep(for: .seconds(0.7))
        let height = animation.group == .island || animation.group == .music ? size.height : 110
        let configuration = SCStreamConfiguration()
        configuration.sourceRect = CGRect(x: 0, y: 0, width: size.width, height: height)
        let scale = max(UserDefaults.standard.integer(forKey: "scale"), 1)
        configuration.width = Int(size.width) * scale
        configuration.height = Int(height) * scale
        configuration.showsCursor = false
        let filter = try await filter(for: window)

        var phases: [String] = [], isOver = false
        let play = Task {
            defer { isOver = true }
            try await animation.play(model)
        }
        let step = UserDefaults.standard.double(forKey: "step")
        var frames: [CGImage] = []
        while !isOver {
            let next = ContinuousClock.now + .seconds(step > 0 ? step : 0.3)
            frames.append(try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration))
            let phase = "\(model.phase)\(model.phase == .announcement ? " \(model.focus?.title ?? "-")" : "")"
            if phases.last != phase { phases.append(phase) }
            try await Task.sleep(until: next)
        }
        try await play.value
        print("\(animation.name): \(frames.count) frames, \(phases.joined(separator: " > "))")
        try SnapshotRenderer.write(SnapshotRenderer.sheet(of: frames), animation.name, folder)
    }
}
#endif
