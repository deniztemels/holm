import Foundation

/// Finds the video call of an event. Accepts nothing but https links to known services,
/// because anyone who sends an invitation controls this text.
public enum MeetingLink {
    /// Subdomains such as `us02web.zoom.us` count too.
    static let domains = ["zoom.us", "meet.google.com", "teams.microsoft.com", "teams.live.com"]

    public static func find(in texts: [String?]) -> URL? {
        for text in texts.compactMap(\.self) {
            for match in text.matches(of: /https:\/\/[^\s<>"'\\]+/.ignoresCase()) {
                let link = String(match.output)
                    .replacing("&amp;", with: "&")
                    .trimmingSuffix { ".,;:!?)]}".contains($0) }
                if let url = URL(string: link), isMeeting(url) { return url }
            }
        }
        return nil
    }

    static func isMeeting(_ url: URL) -> Bool {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == "https",
              parts.user == nil, parts.password == nil, parts.port == nil,
              let host = parts.host?.lowercased(),
              parts.path.count > 1 else { return false }
        return domains.contains { host == $0 || host.hasSuffix("." + $0) }
    }
}

private extension String {
    func trimmingSuffix(while shouldTrim: (Character) -> Bool) -> String {
        var result = self[...]
        while let last = result.last, shouldTrim(last) { result = result.dropLast() }
        return String(result)
    }
}
