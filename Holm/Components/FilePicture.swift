import SwiftUI

/// A picture of what is inside, or the icon of the file.
struct FilePicture: View {
    var url: URL
    var preview: NSImage?
    var size: Double

    var body: some View {
        Group {
            if let preview {
                Image(nsImage: preview)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(.rect(cornerRadius: size * 0.25, style: .continuous))
            } else {
                Image(nsImage: FileIcon.image(for: url))
                    .resizable()
                    .frame(width: size, height: size)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Remembers icons, because macOS takes milliseconds for each and views ask for them again and again.
nonisolated enum FileIcon {
    private nonisolated(unsafe) static let known = NSCache<NSURL, NSImage>()

    /// Safe on every thread, like the cache and the question to macOS.
    static func image(for url: URL) -> NSImage {
        if let image = known.object(forKey: url as NSURL) { return image }
        let image = NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false))
        known.setObject(image, forKey: url as NSURL)
        return image
    }

    /// Fetches the icons before a page needs them.
    @concurrent static func prepare(_ urls: [URL]) async {
        for url in urls { _ = image(for: url) }
    }
}
