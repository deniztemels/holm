#if DEBUG
import ScreenCaptureKit
import SwiftUI

/// Takes pictures and films of the panel and puts them on sheets.
extension SnapshotRenderer {
    typealias Camera = (filter: SCContentFilter, configuration: SCStreamConfiguration)

    static func makeCamera() async throws -> Camera {
        let content = try await SCShareableContent.currentProcess
        guard let display = content.displays.first else { throw CocoaError(.featureUnsupported) }
        let size = IslandLayout.panelSize
        let configuration = SCStreamConfiguration()
        // A wallpaper is worth the whole width of the screen.
        let width = SnapshotBackdrop.picture == nil ? size.width : Double(display.width)
        configuration.sourceRect = CGRect(x: (Double(display.width) - width) / 2, y: 0, width: width, height: size.height)
        configuration.width = Int(width) * 2
        configuration.height = Int(size.height) * 2
        configuration.showsCursor = false
        return (SCContentFilter(display: display, including: content.windows), configuration)
    }

    static func capture(_ camera: Camera) async throws -> CGImage {
        // Nothing can be captured while the display sleeps, and it may only do so for a moment.
        for _ in 0..<20 {
            if let picture = try? await SCScreenshotManager.captureImage(contentFilter: camera.filter, configuration: camera.configuration) { return picture }
            try await Task.sleep(for: .seconds(3))
        }
        return try await SCScreenshotManager.captureImage(contentFilter: camera.filter, configuration: camera.configuration)
    }

    static func film(_ name: String, _ camera: Camera, _ folder: URL, height: Int = 560, seconds: Double = 0.9, every step: Int = 3) async throws {
        let start = ContinuousClock.now
        var frames: [(CGImage, Int)] = []
        while start.duration(to: .now) < .seconds(seconds) {
            let picture = try await capture(camera)
            // Nothing happens below that.
            let top = picture.cropping(to: CGRect(x: 0, y: 0, width: picture.width, height: height)) ?? picture
            frames.append((top, Int(start.duration(to: .now) / .milliseconds(1))))
        }
        // Not every frame is needed to judge a movement.
        let chosen = frames.enumerated().filter { $0.offset % step == 0 }.map(\.element)
        print("film", name, chosen.map(\.1))
        try write(sheet(of: chosen.map(\.0)), "film-\(name)", folder)
    }

    /// Two columns, in the order of `SnapshotBackdrop.allCases`.
    static func sheet(of images: [CGImage]) throws -> CGImage {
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

    static func write(_ image: CGImage, _ name: String, _ folder: URL) throws {
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
            .write(to: folder.appending(path: "\(name).png"))
    }

    static func makeBackdropWindow() -> NSWindow {
        let screen = NSScreen.screens.first?.frame ?? .zero
        let size = SnapshotBackdrop.picture == nil ? CGSize(width: 800, height: 800) : screen.size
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
