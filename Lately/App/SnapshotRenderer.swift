#if DEBUG
import SwiftUI

/// Writes every island state to PNG files when launched with `-snapshots <folder>`.
/// Offscreen rendering cannot show real Liquid Glass, so this only checks layout.
enum SnapshotRenderer {
    static var outputFolder: URL? {
        UserDefaults.standard.string(forKey: "snapshots").map { URL(filePath: $0) }
    }

    static func run(in folder: URL) async {
        await capture("idle", in: folder) { _ in }
        for event in IslandEvent.allCases {
            await capture(event.rawValue, in: folder) { $0.present(event) }
        }
        await capture("expanded", in: folder) { $0.expand() }
        for detail in IslandDetail.allCases {
            await capture("detail-\(detail)", in: folder) { $0.show(detail) }
        }
        NSApp.terminate(nil)
    }

    private static func capture(_ name: String, in folder: URL, prepare: (IslandModel) -> Void) async {
        let model = IslandModel()
        let backdrop = LinearGradient(colors: [.teal, .indigo], startPoint: .top, endPoint: .bottom)
        let view = NSHostingView(rootView: IslandView(model: model).background(backdrop).environment(\.usesFlatGlass, true))
        let frame = CGRect(origin: .zero, size: IslandLayout.panelSize)
        let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        window.setFrameOrigin(CGPoint(x: -5000, y: 0))
        window.orderFrontRegardless()
        prepare(model)
        try? await Task.sleep(for: .seconds(1.2))
        if let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
            view.cacheDisplay(in: view.bounds, to: bitmap)
            let url = folder.appending(path: "\(name).png")
            do {
                try bitmap.representation(using: .png, properties: [:])?.write(to: url)
            } catch {
                NSLog("Snapshot failed: \(error)")
            }
        }
        window.close()
    }
}
#endif
