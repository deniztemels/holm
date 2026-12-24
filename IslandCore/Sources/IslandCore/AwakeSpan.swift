import Foundation

/// How long the Mac stays awake on request.
public enum AwakeSpan: CaseIterable, Sendable {
    case oneHour, twoHours, untilTurnedOff

    /// In seconds. Nothing without an end.
    public var duration: TimeInterval? {
        switch self {
        case .oneHour: 3600
        case .twoHours: 7200
        case .untilTurnedOff: nil
        }
    }

    public func activity(from start: Date) -> Activity {
        let end = duration.map { start + $0 }
        return Activity(
            id: "awake", kind: .awake, title: "Staying awake",
            detail: end.map { "Until \($0.formatted(date: .omitted, time: .shortened))" } ?? "Until you turn it off",
            start: start, end: end, action: .letSleep
        )
    }
}
