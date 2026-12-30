import AppKit
import IslandCore

/// How wide the closed island is for what it says. Wide enough for the longest text of its kind and no wider,
/// because a gap in the middle looks as if something were missing.
enum ClosedMetrics {
    nonisolated static let leading = 7.0
    static let symbol = 20.0
    static let spacing = 7.0
    static let trailing = 12.0
    /// A symbol without a word stands in the middle.
    static let alone = 46.0
    static let clockSize = 14.0
    static let waveform = CGSize(width: 18, height: 12)

    /// The outline is asked for with every movement of the pointer, and there are only a few texts.
    private static var measured: [String: Double] = [:]

    static func isAlone(_ activity: Activity) -> Bool { activity.kind != .music && activity.deadline == nil && activity.since == nil && activity.badge == nil }

    private static func hasClock(_ activity: Activity) -> Bool { activity.deadline != nil || activity.since != nil }

    static func width(for activity: Activity) -> Double {
        guard !isAlone(activity) else { return alone }
        return leading + symbol + spacing + (activity.kind == .music ? waveform.width + 4 : textWidth(for: activity)) + trailing
    }

    /// Room on each side of a camera housing. Both sides are equal, so the camera stays in the middle.
    /// With two activities each side carries one symbol and nothing else.
    static func side(for activity: Activity, hasSecond: Bool) -> Double {
        guard !hasSecond, activity.kind != .music, hasClock(activity) || activity.badge.map(isNumber) == true else { return NotchGeometry.sideWidth }
        let text = hasClock(activity) ? "00m" : steady(activity)
        return (width(of: text) + NotchGeometry.sideWidth - symbol).clamped(to: NotchGeometry.sideWidth...52)
    }

    /// A focus can last two hours.
    private static func isLong(_ activity: Activity) -> Bool {
        guard activity.isStay, let start = activity.start, let deadline = activity.deadline else { return false }
        return deadline.timeIntervalSince(start) > 99 * 60
    }

    private static func textWidth(for activity: Activity) -> Double {
        let text = if hasClock(activity) {
            // Ticking digits must not move the edge.
            // Whoever stays in one app needs no seconds.
            activity.kind.isClock && !activity.isStay ? "00:00" : isLong(activity) ? "000m" : "00m"
        } else {
            steady(activity)
        }
        return width(of: text)
    }

    /// A percentage that counts up must not move the edge either.
    private static func steady(_ activity: Activity) -> String { activity.kind == .downloading ? "00%" : activity.badge ?? "" }

    private static func width(of text: String) -> Double {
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
