import AppKit

/// The cover of one track. A track without a picture still has one, so a change can be seen.
struct Cover: Equatable {
    var track: String
    var image: NSImage?
    /// The user went back, so the cover turns the other way.
    var isBackward = false
}

extension NSImage {
    /// The average color, lifted so that it stays visible on black.
    var accent: NSColor? {
        guard let image = cgImage(forProposedRect: nil, context: nil, hints: nil), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        let isDrawn = pixel.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return true
        }
        guard isDrawn else { return nil }
        let color = NSColor(srgbRed: Double(pixel[0]) / 255, green: Double(pixel[1]) / 255, blue: Double(pixel[2]) / 255, alpha: 1)
        let saturation = color.saturationComponent
        return NSColor(
            hue: color.hueComponent, saturation: saturation < 0.08 ? saturation : min(max(saturation * 1.3, 0.35), 0.75),
            brightness: max(color.brightnessComponent, 0.9), alpha: 1
        )
    }
}
