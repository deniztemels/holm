import AppKit
import ImageIO

/// Reads a picture just large enough for a row, without decoding all of it.
nonisolated enum Thumbnail {
    static func image(from data: Data) -> NSImage? { CGImageSourceCreateWithData(data as CFData, nil).flatMap(image) }

    static func image(at url: URL) -> NSImage? { CGImageSourceCreateWithURL(url as CFURL, nil).flatMap(image) }

    private static func image(from source: CGImageSource) -> NSImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 160
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary).map { NSImage(cgImage: $0, size: .zero) }
    }
}
