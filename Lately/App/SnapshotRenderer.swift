#if DEBUG
import ScreenCaptureKit
import SwiftUI

/// Films the real panel over test backdrops when launched with `-snapshots <folder>`.
/// Every scene becomes one sheet with all backdrops. `-only idle,peek` limits the scenes, `-film YES` adds motion.
/// Only windows of this process are captured, which needs no screen recording permission.
enum SnapshotRenderer {
    static var outputFolder: URL? {
        UserDefaults.standard.string(forKey: "snapshots").map { URL(filePath: $0) }
    }

    static func run(in folder: URL) async {
        let model = IslandModel()
        let controller = IslandController(model: model)
        controller.closesOnOutsideClick = false
        controller.simulatedPointer = SnapshotScene.away
        let window = makeBackdropWindow()
        window.orderFrontRegardless()
        controller.show()
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try await Task.sleep(for: .seconds(0.6))
            let camera = try await makeCamera()
            var sheets: [String: [CGImage]] = [:]
            let only = UserDefaults.standard.string(forKey: "only")?.split(separator: ",").map(String.init)
            let scenes = SnapshotScene.all.filter { only?.contains($0.name) ?? true }
            for backdrop in SnapshotBackdrop.allCases {
                window.contentView = NSHostingView(rootView: SnapshotBackdropView(backdrop: backdrop))
                window.appearance = backdrop.appearance
                controller.appearance = backdrop.appearance
                for scene in scenes {
                    scene.prepare(model, controller)
                    try await Task.sleep(for: .seconds(1.3))
                    sheets[scene.name, default: []].append(try await capture(camera))
                    print("\(backdrop) \(scene.name) key=\(controller.isKey)")
                }
                SnapshotScene.reset(model, controller)
                try await Task.sleep(for: .seconds(0.8))
            }
            for (name, images) in sheets { try write(sheet(of: images), name, folder) }
            if UserDefaults.standard.bool(forKey: "film") {
                model.expand()
                try await film("open", camera, folder)
                model.collapse()
                try await film("close", camera, folder)
            }
        } catch {
            print("Snapshot failed: \(error)")
        }
        NSApp.terminate(nil)
    }

    private typealias Camera = (filter: SCContentFilter, configuration: SCStreamConfiguration)

    private static func makeCamera() async throws -> Camera {
        let content = try await SCShareableContent.currentProcess
        guard let display = content.displays.first else { throw CocoaError(.featureUnsupported) }
        let size = IslandLayout.panelSize
        let configuration = SCStreamConfiguration()
        configuration.sourceRect = CGRect(
            x: Double(display.width) / 2 - size.width / 2, y: 0, width: size.width, height: size.height
        )
        configuration.width = Int(size.width) * 2
        configuration.height = Int(size.height) * 2
        configuration.showsCursor = false
        return (SCContentFilter(display: display, including: content.windows), configuration)
    }

    private static func capture(_ camera: Camera) async throws -> CGImage {
        try await SCScreenshotManager.captureImage(contentFilter: camera.filter, configuration: camera.configuration)
    }

    private static func film(_ name: String, _ camera: Camera, _ folder: URL) async throws {
        let start = ContinuousClock.now
        var frames: [(CGImage, Int)] = []
        while start.duration(to: .now) < .seconds(0.9) {
            frames.append((try await capture(camera), Int(start.duration(to: .now) / .milliseconds(1))))
        }
        for (index, frame) in frames.enumerated() {
            try write(frame.0, "\(name)-\(index + 10)-\(frame.1)ms", folder)
        }
    }

    /// Two columns, in the order of `SnapshotBackdrop.allCases`.
    private static func sheet(of images: [CGImage]) throws -> CGImage {
        guard let first = images.first else { throw CocoaError(.featureUnsupported) }
        let rows = (images.count + 1) / 2
        guard let context = CGContext(
            data: nil, width: first.width * 2, height: first.height * rows, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw CocoaError(.featureUnsupported) }
        for (index, image) in images.enumerated() {
            let origin = CGPoint(x: index % 2 * first.width, y: (rows - 1 - index / 2) * first.height)
            context.draw(image, in: CGRect(origin: origin, size: CGSize(width: first.width, height: first.height)))
        }
        guard let result = context.makeImage() else { throw CocoaError(.featureUnsupported) }
        return result
    }

    private static func write(_ image: CGImage, _ name: String, _ folder: URL) throws {
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
            .write(to: folder.appending(path: "\(name).png"))
    }

    private static func makeBackdropWindow() -> NSWindow {
        let size = CGSize(width: 760, height: 520)
        let screen = NSScreen.screens.first?.frame ?? .zero
        let frame = CGRect(x: screen.midX - size.width / 2, y: screen.maxY - size.height, width: size.width, height: size.height)
        let window = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.level = .statusBar
        window.hidesOnDeactivate = false
        window.ignoresMouseEvents = true
        window.setFrame(frame, display: true)
        return window
    }
}
#endif
