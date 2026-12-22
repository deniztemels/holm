/// Focus and breaks in turn. Holds only where the round stands; `CountdownTimer` keeps the time.
///
/// The next phase never starts by itself, so a Mac that slept through a break does not wake up two rounds later.
public struct Pomodoro: Codable, Equatable, Sendable {
    public enum Phase: String, Codable, Sendable {
        case focus, shortBreak, longBreak

        public var isBreak: Bool { self != .focus }
    }

    /// Lengths in minutes.
    public struct Plan: Codable, Hashable, Sendable {
        public static let classic = Plan(focus: 25, shortBreak: 5, longBreak: 15)
        public static let long = Plan(focus: 50, shortBreak: 10, longBreak: 30)
        public static let all = [classic, long]

        public var focus: Int
        public var shortBreak: Int
        public var longBreak: Int

        public func minutes(for phase: Phase) -> Int {
            switch phase {
            case .focus: focus
            case .shortBreak: shortBreak
            case .longBreak: longBreak
            }
        }
    }

    public static let rounds = 4
    /// One full cycle, ending with the long break.
    public static let steps: [Phase] = (1...rounds).flatMap { [.focus, $0 == rounds ? .longBreak : .shortBreak] }

    public let plan: Plan
    /// Position in `steps`.
    public private(set) var step = 0

    public init(plan: Plan) {
        self.plan = plan
    }

    public var phase: Phase { Self.steps[step % Self.steps.count] }
    /// Counts from one. A break belongs to the focus before it.
    public var round: Int { step / 2 + 1 }
    public var minutes: Int { plan.minutes(for: phase) }
    public var next: Phase { Self.steps[(step + 1) % Self.steps.count] }

    /// After the long break a new cycle begins.
    public mutating func advance() {
        step = (step + 1) % Self.steps.count
    }
}
