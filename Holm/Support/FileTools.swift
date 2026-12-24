import ImageIO
import IslandCore
import PDFKit
import UniformTypeIdentifiers

/// Makes new files out of the ones on the shelf. The originals are only read.
nonisolated enum FileTools {
    enum Failure: Error { case unreadable, locked, notSmaller, notSaved }

    /// Large enough for a screen, small enough for a mail.
    private static let smallSide = 1600

    private static func type(of url: URL) -> UTType? { UTType(filenameExtension: url.pathExtension) }

    static func isPDF(_ url: URL) -> Bool { type(of: url)?.conforms(to: .pdf) == true }

    /// A still picture that macOS can read. Of a moving one only the first moment would be left.
    static func isPicture(_ url: URL) -> Bool {
        guard let type = type(of: url), type.conforms(to: .image), !type.conforms(to: .gif) else { return false }
        return (CGImageSourceCopyTypeIdentifiers() as? [String])?.contains(type.identifier) == true
    }

    static func isJPEG(_ url: URL) -> Bool { type(of: url)?.conforms(to: .jpeg) == true }

    // MARK: Tools

    @concurrent static func makeSmaller(_ url: URL) async throws(Failure) -> URL {
        let name = url.deletingPathExtension().lastPathComponent + " small"
        guard let old = size(of: url) else { throw .unreadable }
        func check(_ file: URL) throws(Failure) {
            // A few bytes less are not worth another file.
            guard let new = size(of: file), new < old / 10 * 9 else { throw .notSmaller }
        }
        if isPDF(url) {
            let document = try open(url)
            return try save(name, "pdf", beside: url, check: check) { file in
                document.write(to: file, withOptions: [.saveImagesAsJPEGOption: true, .optimizeImagesForScreenOption: true])
            }
        }
        let picture = try read(url, side: smallSide)
        // JPEG knows no transparency.
        let isClear = hasTransparency(picture)
        return try save(name, isClear ? "png" : "jpg", beside: url, check: check) { write(picture, as: isClear ? .png : .jpeg, quality: 0.75, to: $0) }
    }

    @concurrent static func convertToJPEG(_ url: URL) async throws(Failure) -> URL {
        let picture = try onWhite(read(url, side: nil))
        let facts = facts(of: url)
        return try save(url.deletingPathExtension().lastPathComponent, "jpg", beside: url) { write(picture, as: .jpeg, quality: 0.9, facts: facts, to: $0) }
    }

    /// In the order of the shelf, beside the first one.
    @concurrent static func combine(_ urls: [URL]) async throws(Failure) -> URL {
        guard let first = urls.first else { throw .unreadable }
        let result = PDFDocument()
        for url in urls {
            let document = try open(url)
            for index in 0..<document.pageCount {
                guard let page = document.page(at: index)?.copy() as? PDFPage else { throw .unreadable }
                result.insert(page, at: result.pageCount)
            }
        }
        return try save("Combined", "pdf", beside: first) { result.write(to: $0) }
    }

    static func size(of url: URL) -> Int64? {
        (try? FileManager.default.attributesOfItem(atPath: url.path(percentEncoded: false)))?[.size].flatMap { ($0 as? NSNumber)?.int64Value }
    }

    // MARK: Reading and writing

    private static func open(_ url: URL) throws(Failure) -> PDFDocument {
        guard let document = PDFDocument(url: url) else { throw .unreadable }
        guard !document.isLocked, document.allowsCopying else { throw .locked }
        return document
    }

    /// Upright, and never larger than it is.
    private static func read(_ url: URL, side: Int?) throws(Failure) -> CGImage {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let facts = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = facts[kCGImagePropertyPixelWidth] as? Int, let height = facts[kCGImagePropertyPixelHeight] as? Int else { throw .unreadable }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: min(max(width, height), side ?? .max)
        ]
        guard let picture = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { throw .unreadable }
        return picture
    }

    /// When and with what it was taken. The picture itself is already upright.
    private static func facts(of url: URL) -> [CFString: Any] {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let all = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else { return [:] }
        var facts = all.filter { [kCGImagePropertyExifDictionary, kCGImagePropertyGPSDictionary, kCGImagePropertyIPTCDictionary].contains($0.key) }
        if var camera = all[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            camera[kCGImagePropertyTIFFOrientation] = nil
            facts[kCGImagePropertyTIFFDictionary] = camera
        }
        return facts
    }

    /// Many pictures could have transparent places and have none, such as every screenshot of a whole screen.
    private static func hasTransparency(_ picture: CGImage) -> Bool {
        guard ![.none, .noneSkipFirst, .noneSkipLast].contains(picture.alphaInfo) else { return false }
        var alpha = [UInt8](repeating: 0, count: picture.width * picture.height)
        let isDrawn = alpha.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(
                data: bytes.baseAddress, width: picture.width, height: picture.height, bitsPerComponent: 8, bytesPerRow: picture.width,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
            ) else { return false }
            context.draw(picture, in: CGRect(x: 0, y: 0, width: picture.width, height: picture.height))
            return true
        }
        return !isDrawn || alpha.contains { $0 < 250 }
    }

    private static func onWhite(_ picture: CGImage) -> CGImage {
        guard hasTransparency(picture), let context = CGContext(
            data: nil, width: picture.width, height: picture.height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return picture }
        let area = CGRect(x: 0, y: 0, width: picture.width, height: picture.height)
        context.setFillColor(.white)
        context.fill(area)
        context.draw(picture, in: area)
        return context.makeImage() ?? picture
    }

    private static func write(_ picture: CGImage, as type: UTType, quality: Double, facts: [CFString: Any] = [:], to url: URL) -> Bool {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(destination, picture, facts.merging([kCGImageDestinationLossyCompressionQuality: quality]) { $1 } as CFDictionary)
        return CGImageDestinationFinalize(destination)
    }

    /// Written somewhere else first and then moved, because a move never replaces a file.
    private static func save(
        _ name: String, _ fileExtension: String, beside original: URL, check: (URL) throws(Failure) -> Void = { _ in }, write: (URL) -> Bool
    ) throws(Failure) -> URL {
        let files = FileManager.default
        let folder = original.deletingLastPathComponent()
        guard let workshop = try? files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: folder, create: true) else { throw .notSaved }
        defer { try? files.removeItem(at: workshop) }
        let draft = workshop.appending(path: "draft.\(fileExtension)")
        guard write(draft) else { throw .notSaved }
        try check(draft)
        for candidate in NewFileName.candidates(name, fileExtension) {
            let target = folder.appending(path: candidate, directoryHint: .notDirectory)
            do {
                try files.moveItem(at: draft, to: target)
                return target.standardizedFileURL
            } catch CocoaError.fileWriteFileExists {
                continue
            } catch {
                throw .notSaved
            }
        }
        throw .notSaved
    }
}
