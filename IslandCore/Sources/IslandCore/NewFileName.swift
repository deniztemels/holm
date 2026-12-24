import Foundation

/// Names for a file that is made from another one. Never the name of something that exists.
public enum NewFileName {
    /// "photo small.jpg", then "photo small 2.jpg" and so on, as the Finder does it.
    public static func candidates(_ name: String, _ fileExtension: String) -> some Sequence<String> {
        (1...999).lazy.map { "\(name)\($0 == 1 ? "" : " \($0)").\(fileExtension)" }
    }

    /// "1.2 MB, was 4.8 MB"
    public static func comparison(new: Int64, old: Int64) -> String {
        let style = ByteCountFormatStyle(style: .file, locale: Locale(identifier: "en_US"))
        return "\(new.formatted(style)), was \(old.formatted(style))"
    }
}
