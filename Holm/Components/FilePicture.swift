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

/// The icon of an app that may not be open, or nothing if it is gone.
nonisolated enum AppIcon {
    private nonisolated(unsafe) static let places = NSCache<NSString, NSURL>()

    static func image(of app: String) -> NSImage? {
        if let place = places.object(forKey: app as NSString) { return FileIcon.image(for: place as URL) }
        // Safari is a link to its real place, and the icon of a link has an arrow on it.
        guard let place = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app)?.resolvingSymlinksInPath() else { return nil }
        places.setObject(place as NSURL, forKey: app as NSString)
        return FileIcon.image(for: place)
    }

    /// Fetches the icons before a page needs them.
    @concurrent static func prepare(_ apps: [String]) async {
        for app in apps { _ = image(of: app) }
    }
}
