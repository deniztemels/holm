import AppKit
import IslandCore

/// How wide the closed island is for what it says. Wide enough for the longest text of its kind and no wider,
/// because a gap in the middle looks as if something were missing.
enum ClosedMetrics {
    nonisolated static let leading = 7.0
    static let symbol = 20.0
    static let spacing = 7.0
    static let trailing = 12.0
    static let clockSize = 14.0
    static let waveform = CGSize(width: 18, height: 12)

    /// The outline is asked for with every movement of the pointer, and there are only a few texts.
    private static var measured: [String: Double] = [:]

    static func width(for activity: Activity) -> Double {
        leading + symbol + spacing + (activity.kind == .music ? waveform.width + 4 : textWidth(for: activity)) + trailing
    }

    private static func textWidth(for activity: Activity) -> Double {
        let text = if activity.deadline != nil {
            // Ticking digits must not move the edge.
            activity.kind.isCountdown ? "00:00" : "00m"
        } else {
            activity.badge ?? ""
        }
        if let width = measured[text] { return width }
        let width = NSAttributedString(string: text, attributes: [.font: font(for: text)]).size().width.rounded(.up)
        measured[text] = width
        return width
    }

    static func isNumber(_ text: String) -> Bool { text.first?.isNumber ?? false }

    private static func font(for text: String) -> NSFont {
        guard isNumber(text) else { return .systemFont(ofSize: 13, weight: .semibold) }
        let digits = NSFont.monospacedDigitSystemFont(ofSize: clockSize, weight: .semibold)
        return digits.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: clockSize) } ?? digits
    }
}
