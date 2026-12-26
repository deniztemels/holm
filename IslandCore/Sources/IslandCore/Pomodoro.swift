/// Focus and breaks in turn. Holds only where the round stands; `CountdownTimer` keeps the time.
///
/// The next phase never starts by itself, so a Mac that slept through a break does not wake up two rounds later.
public struct Pomodoro: Codable, Equatable, Sendable {
    public enum Phase: String, Codable, Sendable {
        case focus, shortBreak, longBreak

        public var isBreak: Bool { self != .focus }
    }

    /// Lengths in minutes, and how often there is a focus before the long break.
    public struct Plan: Codable, Hashable, Sendable {
        public static let classic = Plan(focus: 25, shortBreak: 5, longBreak: 15)
        public static let long = Plan(focus: 50, shortBreak: 10, longBreak: 30)
        public static let all = [classic, long]

        public var focus: Int
        public var shortBreak: Int
        public var longBreak: Int
        public var rounds = 4

        /// One of the four numbers, with what can be chosen for it.
        public enum Part: CaseIterable, Sendable {
            case focus, shortBreak, longBreak, rounds

            public var range: ClosedRange<Int> {
                switch self {
                case .focus: 1...120
                case .shortBreak: 1...30
                case .longBreak: 1...60
                case .rounds: 1...8
                }
            }
        }

        public init(focus: Int, shortBreak: Int, longBreak: Int, rounds: Int = 4) {
            self.focus = focus
            self.shortBreak = shortBreak
            self.longBreak = longBreak
            self.rounds = rounds
            for part in Part.allCases { self[part] = self[part] }
        }

        /// Plans from before the rounds could be chosen have none.
        public init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            self.init(
                focus: try values.decode(Int.self, forKey: .focus), shortBreak: try values.decode(Int.self, forKey: .shortBreak),
                longBreak: try values.decode(Int.self, forKey: .longBreak), rounds: try values.decodeIfPresent(Int.self, forKey: .rounds) ?? 4
            )
        }

        public subscript(part: Part) -> Int {
            get {
                switch part {
                case .focus: focus
                case .shortBreak: shortBreak
                case .longBreak: longBreak
                case .rounds: rounds
                }
            }
            set {
                let value = newValue.clamped(to: part.range)
                switch part {
                case .focus: focus = value
                case .shortBreak: shortBreak = value
                case .longBreak: longBreak = value
                case .rounds: rounds = value
                }
            }
        }

        /// One full cycle, ending with the long break.
        public var steps: [Phase] { (1...rounds).flatMap { [.focus, $0 == rounds ? .longBreak : .shortBreak] } }

        /// Until the last focus is done. The long break after it is no work anymore.
        public var minutesOfWork: Int { focus * rounds + shortBreak * (rounds - 1) }

        public func minutes(for phase: Phase) -> Int {
            switch phase {
            case .focus: focus
            case .shortBreak: shortBreak
            case .longBreak: longBreak
            }
        }
    }

    public let plan: Plan
    /// Position in the steps of the plan.
    public private(set) var step = 0

    public init(plan: Plan) {
        self.plan = plan
    }

    public var phase: Phase { plan.steps[step % plan.steps.count] }
    /// Counts from one. A break belongs to the focus before it.
    public var round: Int { step / 2 + 1 }
    public var minutes: Int { plan.minutes(for: phase) }
    public var next: Phase { plan.steps[(step + 1) % plan.steps.count] }

    /// After the long break a new cycle begins.
    public mutating func advance() {
        step = (step + 1) % plan.steps.count
    }
}
