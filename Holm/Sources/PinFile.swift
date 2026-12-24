import Foundation
import IslandCore

/// The copies that the user pinned. The only ones that are ever written to disk.
struct PinFile {
    static let standard = PinFile(url: .applicationSupportDirectory.appending(path: "Holm/pinned.plist"))

    var url: URL

    func read() -> [ClipboardItem] {
        (try? PropertyListDecoder().decode([ClipboardItem].self, from: Data(contentsOf: url))) ?? []
    }

    func write(_ items: [ClipboardItem]) {
        let files = FileManager.default
        guard !items.isEmpty else {
            try? files.removeItem(at: url)
            return
        }
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        guard let data = try? encoder.encode(items) else { return }
        try? files.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
        // Nobody else on this Mac has to read them.
        try? files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path(percentEncoded: false))
    }
}
