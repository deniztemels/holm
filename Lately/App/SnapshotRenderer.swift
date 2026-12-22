#if DEBUG
import ScreenCaptureKit
import SwiftUI

/// Films the real panel over a test backdrop when launched with `-snapshots <folder>`.
/// Only windows of this process are captured, which needs no screen recording permission.
enum SnapshotRenderer {
    static var outputFolder: URL? {
        UserDefaults.standard.string(forKey: "snapshots").map { URL(filePath: $0) }
    }

    static func run(in folder: URL) async {
        let model = IslandModel()
        let controller = IslandController(model: model)
        controller.closesOnOutsideClick = false
        let backdrop = makeBackdrop()
        backdrop.orderFrontRegardless()
        controller.show()
        do {
            try await Task.sleep(for: .seconds(0.6))
            let camera = try await makeCamera()
            try await still("idle", camera, folder)
            for event in IslandEvent.allCases {
                model.present(event)
                try await Task.sleep(for: .seconds(1))
                try await still(event.rawValue, camera, folder)
            }
            model.collapse()
            try await Task.sleep(for: .seconds(1))
            model.expand()
            try await film("open", camera, folder)
            try await Task.sleep(for: .seconds(0.8))
            try await still("expanded", camera, folder)
            for detail in IslandDetail.allCases {
                model.show(detail)
                try await Task.sleep(for: .seconds(1))
                try await still("detail-\(detail)", camera, folder)
            }
            model.expand()
            try await Task.sleep(for: .seconds(1))
            model.collapse()
            try await film("close", camera, folder)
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

    private static func still(_ name: String, _ camera: Camera, _ folder: URL) async throws {
        let image = try await SCScreenshotManager.captureImage(contentFilter: camera.filter, configuration: camera.configuration)
        try write(image, name, folder)
    }

    private static func film(_ name: String, _ camera: Camera, _ folder: URL) async throws {
        let start = ContinuousClock.now
        var frames: [(CGImage, Int)] = []
        while start.duration(to: .now) < .seconds(0.9) {
            let image = try await SCScreenshotManager.captureImage(contentFilter: camera.filter, configuration: camera.configuration)
            frames.append((image, Int(start.duration(to: .now) / .milliseconds(1))))
        }
        for (index, frame) in frames.enumerated() {
            try write(frame.0, "\(name)-\(index + 10)-\(frame.1)ms", folder)
        }
    }

    private static func write(_ image: CGImage, _ name: String, _ folder: URL) throws {
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
            .write(to: folder.appending(path: "\(name).png"))
    }

    private static func makeBackdrop() -> NSWindow {
        let size = CGSize(width: 760, height: 360)
        let screen = NSScreen.screens.first?.frame ?? .zero
        let frame = CGRect(x: screen.midX - size.width / 2, y: screen.maxY - size.height, width: size.width, height: size.height)
        let window = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.level = .statusBar
        window.hidesOnDeactivate = false
        window.contentView = NSHostingView(rootView: SnapshotBackdrop())
        window.setFrame(frame, display: true)
        return window
    }
}
#endif
