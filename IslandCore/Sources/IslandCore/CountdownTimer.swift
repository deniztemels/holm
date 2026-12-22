import Foundation

/// A timer that stores when it ends instead of counting, so sleep and relaunch cannot make it drift.
public struct CountdownTimer: Codable, Equatable, Sendable {
    public enum State: Codable, Equatable, Sendable {
        case running(until: Date)
        case paused(remaining: TimeInterval)
    }

    public static let allowedMinutes = 1...180

    public private(set) var duration: TimeInterval
    public private(set) var state: State

    public init(minutes: Int, startingAt now: Date) {
        let minutes = min(max(minutes, Self.allowedMinutes.lowerBound), Self.allowedMinutes.upperBound)
        duration = Double(minutes) * 60
        state = .running(until: now + duration)
    }

    public func remaining(at now: Date) -> TimeInterval {
        switch state {
        case .running(let end): max(end.timeIntervalSince(now), 0)
        case .paused(let remaining): remaining
        }
    }

    public func isFinished(at now: Date) -> Bool { remaining(at: now) <= 0 }

    public var isPaused: Bool {
        if case .paused = state { true } else { false }
    }

    public mutating func pause(at now: Date) {
        guard !isPaused, !isFinished(at: now) else { return }
        state = .paused(remaining: remaining(at: now))
    }

    public mutating func resume(at now: Date) {
        guard case .paused(let remaining) = state else { return }
        state = .running(until: now + remaining)
    }

    /// A finished timer starts again with only the added time.
    public mutating func extend(byMinutes minutes: Int, at now: Date) {
        let extra = Double(minutes) * 60
        if isFinished(at: now) {
            duration = extra
            state = .running(until: now + extra)
            return
        }
        duration += extra
        switch state {
        case .running(let end): state = .running(until: end + extra)
        case .paused(let remaining): state = .paused(remaining: remaining + extra)
        }
    }

    /// Publishes the countdown and its end together. The board switches between them when the time comes.
    public func activities(in pomodoro: Pomodoro? = nil) -> [Activity] {
        let kind: Activity.Kind = pomodoro?.phase.isBreak == true ? .breakRunning : .timerRunning
        let title = switch pomodoro?.phase {
        case .focus: "Focus"
        case .shortBreak: "Break"
        case .longBreak: "Long break"
        case nil: "\(Int((duration / 60).rounded())) min timer"
        }
        let round = pomodoro.map { "Round \($0.round) of \(Pomodoro.rounds)" }
        switch state {
        case .running(let end):
            return [
                Activity(
                    id: "timer", kind: kind, title: title, detail: round ?? "",
                    start: end - duration, end: end, deadline: end, action: .pauseTimer
                ),
                finished(at: end, title: title, in: pomodoro)
            ]
        case .paused(let remaining):
            let left = Int((remaining / 60).rounded(.up))
            let seconds = Int(remaining.rounded(.up))
            return [
                Activity(
                    id: "timer", kind: kind, title: title, detail: "Paused, \(left) min left",
                    // The same clock as while it runs, only standing still.
                    badge: seconds < 3600 ? "\(seconds / 60):\(seconds % 60 < 10 ? "0" : "")\(seconds % 60)" : "\(left)m",
                    action: .resumeTimer, progress: duration > 0 ? remaining / duration : 0
                )
            ]
        }
    }

    private func finished(at end: Date, title: String, in pomodoro: Pomodoro?) -> Activity {
        // The end is part of the identifier, so every finished timer is announced.
        var activity = Activity(
            id: "timer-finished-\(end.timeIntervalSinceReferenceDate)", kind: .timerFinished,
            title: "Time is up", detail: title, badge: "Done", start: end, end: end + 3600, action: .stopTimer
        )
        if let pomodoro {
            let isBreakNext = pomodoro.next.isBreak
            activity.title = isBreakNext ? "Time for a break" : "Back to focus"
            activity.detail = "\(pomodoro.plan.minutes(for: pomodoro.next)) min"
            activity.action = isBreakNext ? .startBreak : .startFocus
            activity.badge = isBreakNext ? "Break" : "Focus"
            activity.symbol = isBreakNext ? "cup.and.saucer.fill" : "timer"
        }
        return activity
    }
}
