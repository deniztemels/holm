import Foundation

/// One thing that was copied, in the formats needed to copy it again.
public struct ClipboardItem: Identifiable, Equatable, Codable, Sendable {
    public enum Content: Equatable, Codable, Sendable {
        case text(String)
        case link(String)
        case files([URL])
        case image
    }

    public let id: UUID
    public var content: Content
    /// One entry for every object, because several files are copied as several objects.
    public var parts: [[String: Data]]
    /// The app that was in front.
    public var source: String?
    /// Its bundle identifier, for the icon. What was pinned by an older version has none.
    public var app: String?

    public init(id: UUID = UUID(), content: Content, parts: [[String: Data]], source: String? = nil, app: String? = nil) {
        self.id = id
        self.content = content
        self.parts = parts
        self.source = source
        self.app = app
    }

    public var size: Int { parts.reduce(0) { $0 + $1.values.reduce(0) { $0 + $1.count } } }

    /// A search looks no further into a text. That is about a hundred pages.
    static let searchedLength = 200_000

    /// What a search looks through, with the name of the app. Takes milliseconds for a long text, so it is worth keeping.
    public var searchKey: String {
        let content = switch content {
        case .text(let text), .link(let text): String(text.prefix(Self.searchedLength))
        case .files(let urls): urls.map(\.lastPathComponent).joined(separator: " ")
        case .image: "image"
        }
        return "\(content) \(source ?? "")".searchKey
    }

    /// One line for a row. Only looks at the beginning, however long the text is.
    public var line: String {
        switch content {
        case .text(let text):
            text.drop(while: \.isWhitespace).prefix(120).trimmingCharacters(in: .whitespacesAndNewlines).replacing(/\s+/, with: " ")
        case .link(let link): String(link.trimmingPrefix(/https?:\/\/(www\.)?/).prefix(120))
        case .files(let urls): urls.count == 1 ? urls[0].lastPathComponent : "\(urls.count) files"
        case .image: "Image"
        }
    }

    /// The color that a text like `#1DB954` or `#FFF` stands for. Without the sign it could be any number.
    public var color: CalendarEvent.RGB? {
        guard case .text(let text) = content, text.utf8.count < 40 else { return nil }
        let code = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard code.first == "#", code.dropFirst().allSatisfy({ $0.isASCII && $0.isHexDigit }) else { return nil }
        var digits = String(code.dropFirst())
        if digits.count == 3 { digits = digits.map { "\($0)\($0)" }.joined() }
        guard digits.count == 6, let value = Int(digits, radix: 16) else { return nil }
        func part(_ shift: Int) -> Double { Double(value >> shift & 0xFF) / 255 }
        return .init(red: part(16), green: part(8), blue: part(0))
    }

    /// The same thing copied from two apps differs in its formatting, but not for the eye.
    func isSame(as other: ClipboardItem) -> Bool {
        content == .image ? parts == other.parts : content == other.content
    }
}

/// The last things that were copied, newest first, and what the user pinned. Only the pinned ones outlive Holm.
public struct ClipboardHistory: Equatable, Sendable {
    public static let limit = 20
    /// A single copy above this is left out, and older ones make room so that all together stay below the second.
    public static let itemSize = 10_000_000
    public static let totalSize = 60_000_000

    public private(set) var items: [ClipboardItem] = []
    /// Above all others, and not part of any limit but their own.
    public private(set) var pinned: [ClipboardItem] = []

    public init(pinned: [ClipboardItem] = []) {
        self.pinned = pinned
    }

    public var all: [ClipboardItem] { pinned + items }

    /// Every word has to be somewhere in it, or in the name of its app.
    public func matching(_ query: String, key: (ClipboardItem) -> String = \.searchKey) -> [ClipboardItem] {
        let words = query.searchKey.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return all }
        return all.filter { item in
            let key = key(item)
            return words.allSatisfy(key.contains)
        }
    }

    public func isPinned(_ id: UUID) -> Bool { pinned.contains { $0.id == id } }

    /// Pins a copy, or lets a pinned one go back to the others. Returns false if there is no room.
    @discardableResult
    public mutating func togglePin(_ id: UUID) -> Bool {
        if let index = pinned.firstIndex(where: { $0.id == id }) {
            add(pinned.remove(at: index))
            return true
        }
        guard pinned.count < Self.limit, let index = items.firstIndex(where: { $0.id == id }) else { return false }
        pinned.append(items.remove(at: index))
        return true
    }

    public mutating func add(_ item: ClipboardItem) {
        guard item.size <= Self.itemSize, !pinned.contains(where: { $0.isSame(as: item) }) else { return }
        var item = item
        if let index = items.firstIndex(where: { $0.isSame(as: item) }) {
            // The row moves up instead of a second one turning up.
            item = ClipboardItem(id: items[index].id, content: item.content, parts: item.parts, source: item.source, app: item.app)
            items.remove(at: index)
        }
        items.insert(item, at: 0)
        while items.count > Self.limit || items.reduce(0, { $0 + $1.size }) > Self.totalSize { items.removeLast() }
    }

    public mutating func remove(_ id: UUID) {
        items.removeAll { $0.id == id }
        pinned.removeAll { $0.id == id }
    }

    /// What is pinned stays.
    public mutating func removeAll() { items = [] }
}

/// What may be read from the clipboard. Decided by the names of the formats, before any content is touched.
public enum ClipboardFormat {
    public static let text = "public.utf8-plain-text"
    public static let file = "public.file-url"
    public static let images = ["public.png", "public.tiff"]
    /// Kept so that a copy keeps its formatting.
    static let rich = ["public.rtf", "public.html"]

    /// Password managers mark what nobody should keep. See nspasteboard.org.
    private static let secret: Set<String> = [
        "org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType", "org.nspasteboard.AutoGeneratedType",
        "com.agilebits.onepassword", "de.petermaurer.TransientPasteboardType", "com.typeit4me.clipping",
        "Pasteboard generator type"
    ]

    public static func isSecret(_ types: some Sequence<String>) -> Bool { types.contains(where: secret.contains) }

    /// The formats worth reading of one object. An image also comes with a file or a text that says more.
    public static func wanted(from types: [String]) -> [String] {
        if types.contains(file) { return [file] + (types.contains(text) ? [text] : []) }
        if types.contains(text) { return [text] + rich.filter(types.contains) }
        return images.first(where: types.contains).map { [$0] } ?? []
    }

    public static func content(of parts: [[String: Data]]) -> ClipboardItem.Content? {
        let files = parts.compactMap { $0[file].flatMap { URL(dataRepresentation: $0, relativeTo: nil) } }
        if !files.isEmpty { return .files(files) }
        let text = parts.compactMap { $0[Self.text].flatMap { String(data: $0, encoding: .utf8) } }.joined(separator: "\n")
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            let isLink = !trimmed.contains(where: \.isWhitespace) && ["http", "https"].contains(URL(string: trimmed)?.scheme?.lowercased())
            return isLink ? .link(trimmed) : .text(text)
        }
        return parts.contains { part in images.contains { part[$0] != nil } } ? .image : nil
    }
}
