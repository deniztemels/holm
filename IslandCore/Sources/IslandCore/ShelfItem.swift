import Foundation

/// Something the user parked for later: a reference to a file, or a link or a text that lives on the shelf itself.
public enum ShelfItem: Hashable, Codable, Sendable {
    case file(URL)
    case link(URL, title: String?)
    case text(String)

    /// Enough for a whole book chapter, and still nothing for the memory.
    public static let longestText = 500_000

    /// What a drag brings. Files say the most, then links, then plain text.
    public static func items(files: [URL], links: [URL], linkTitle: String?, text: String?) -> [ShelfItem] {
        if !files.isEmpty { return files.filter(\.isFileURL).map { .file($0.standardizedFileURL) } }
        let links = links.filter(isWeb)
        if !links.isEmpty {
            let title = links.count == 1 ? linkTitle?.trimmingCharacters(in: .whitespacesAndNewlines) : nil
            return links.map { .link($0, title: title?.isEmpty == false && title != $0.absoluteString ? title : nil) }
        }
        guard let text, text.count <= longestText else { return [] }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        if !trimmed.contains(where: \.isWhitespace), let url = URL(string: trimmed), isWeb(url) { return [.link(url, title: nil)] }
        return [.text(text)]
    }

    private static func isWeb(_ url: URL) -> Bool { ["http", "https"].contains(url.scheme?.lowercased()) && url.host() != nil }

    public var file: URL? { if case .file(let url) = self { url } else { nil } }

    public var isLink: Bool { if case .link = self { true } else { false } }

    public var title: String {
        switch self {
        case .file(let url): url.lastPathComponent
        case .link(let url, let title): title ?? Self.site(of: url)
        // A long text is cut anyway, and laying all of it out would be slow.
        case .text(let text): String(text.split(whereSeparator: \.isNewline).lazy.map { $0.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty }?.prefix(120) ?? "")
        }
    }

    public var detail: String {
        switch self {
        case .file(let url): url.deletingLastPathComponent().lastPathComponent
        case .link(let url, let title): title == nil ? url.path().count > 1 ? String(url.path().prefix(120)) : "Link" : Self.site(of: url)
        case .text: "Text"
        }
    }

    /// Links and texts below each other, for a place that takes one text. Files are not part of it.
    public static func text(of items: [ShelfItem]) -> String? {
        let lines = items.compactMap { item -> String? in
            switch item {
            case .file: nil
            case .link(let url, _): url.absoluteString
            case .text(let text): text.trimmingCharacters(in: .newlines)
            }
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    private static func site(of url: URL) -> String {
        let host = url.host() ?? url.absoluteString
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    /// The same page may come with and without its name.
    func isSame(as other: ShelfItem) -> Bool {
        if case .link(let url, _) = self, case .link(let otherURL, _) = other { return url == otherURL }
        return self == other
    }
}
