import Foundation

/// One thing that may deserve attention. Sources publish these, the island shows the most important one.
public struct Activity: Identifiable, Equatable, Sendable {
    /// Declared from most to least important.
    public enum Kind: Int, CaseIterable, Sendable, Codable {
        case agentWaiting
        case timerFinished
        case eventSoon
        case reminderDue
        case batteryCritical
        case systemStrained
        case timerRunning
        case breakRunning
        case stopwatch
        case camera
        case microphone
        case agentRunning
        case downloading
        case agentFinished
        case music
        /// Only seen while there is nothing else.
        case awake
        // Short notices. They are shown once and never take a place among the others.
        case powerConnected
        case batteryLow
        case outputConnected
        case screenshotTaken
        case downloadFinished
        case connectionLost
        case connectionBack
        case diskConnected
        case diskEjected
        /// The way out for whoever stays in a few apps.
        case stay

        public var priority: Int { rawValue }

        /// A countdown that is not over yet.
        public var isCountdown: Bool { self == .timerRunning || self == .breakRunning }

        /// A clock the user started, whether it still runs or calls.
        public var isClock: Bool { isCountdown || self == .timerFinished || self == .stopwatch }

        /// Says how full the battery of the Mac is.
        public var isBattery: Bool { self == .powerConnected || self == .batteryLow || self == .batteryCritical }

        /// Has its moment when it is announced and does not stay in the closed island after that.
        /// The words of a calendar would take the place of a timer or a song for a quarter of an hour.
        public var isOnlyAnnounced: Bool { self == .eventSoon || self == .reminderDue }

        /// Goes on quietly and has its own page, so the waves of a song may take the second place from it.
        public var givesWayToMusic: Bool {
            switch self {
            case .timerRunning, .breakRunning, .stopwatch, .agentRunning, .downloading, .agentFinished: true
            default: false
            }
        }

        /// Whether the island may open by itself when this appears.
        public var isAnnounced: Bool {
            switch self {
            case .agentWaiting, .timerFinished, .eventSoon, .reminderDue, .batteryCritical, .systemStrained, .agentFinished: true
            case .timerRunning, .breakRunning, .stopwatch, .camera, .microphone, .agentRunning, .downloading, .music, .awake: false
            case .powerConnected, .batteryLow, .outputConnected, .screenshotTaken, .downloadFinished, .connectionLost, .connectionBack, .diskConnected, .diskEjected, .stay: false
            }
        }

        /// Worth covering a full-screen app or coming back from hiding.
        public var isImportant: Bool {
            switch self {
            case .agentWaiting, .timerFinished, .eventSoon, .reminderDue, .batteryCritical, .stay: true
            default: false
            }
        }

        public var isNotice: Bool {
            switch self {
            case .powerConnected, .batteryLow, .outputConnected, .screenshotTaken, .downloadFinished, .connectionLost, .connectionBack, .diskConnected, .diskEjected, .stay: true
            default: false
            }
        }

        /// These wait for an answer, so they are announced every time.
        public var ignoresRepeatLimit: Bool { self == .agentWaiting || self == .timerFinished }
    }

    public enum Action: Equatable, Sendable {
        case join(URL)
        case completeReminder(String)
        case stopTimer
        case pauseTimer
        case resumeTimer
        case startBreak
        case startFocus
        case togglePlayback
        case letSleep
        case muteMicrophone
        case unmuteMicrophone
        case addToShelf(URL)
        case eject(URL)

        /// Leaves nothing to say about what it answers.
        public var isAnswer: Bool {
            switch self {
            case .join, .completeReminder, .stopTimer, .startBreak, .startFocus: true
            default: false
            }
        }
    }

    public var id: String
    public var kind: Kind
    public var title: String
    public var detail: String
    /// A word or a number for the closed island, which would otherwise be half empty. A deadline provides its own text.
    public var badge: String?
    /// How much of something is left, from zero to one, while no clock moves it.
    public var progress: Double?
    /// Replaces the symbol of the kind.
    public var symbol: String?
    /// Visible from `start` until `end`. A missing date leaves that side open.
    public var start: Date?
    public var end: Date?
    /// The moment a countdown runs toward.
    public var deadline: Date?
    /// The moment a stopwatch counts from.
    public var since: Date?
    /// A clock that stands still.
    public var isPaused = false
    /// A focus that keeps somebody in one app.
    public var isStay = false
    public var action: Action?

    public init(
        id: String, kind: Kind, title: String, detail: String = "", badge: String? = nil,
        start: Date? = nil, end: Date? = nil, deadline: Date? = nil, action: Action? = nil,
        symbol: String? = nil, progress: Double? = nil, since: Date? = nil, isPaused: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.detail = detail
        self.badge = badge
        self.start = start
        self.end = end
        self.deadline = deadline
        self.action = action
        self.symbol = symbol
        self.progress = progress
        self.since = since
        self.isPaused = isPaused
    }

    /// After a relaunch or a long sleep the beginning is no news anymore.
    public func hasJustBegun(at now: Date) -> Bool {
        guard let start else { return false }
        return now >= start && now.timeIntervalSince(start) < 10
    }

    public func isVisible(at now: Date) -> Bool {
        if let start, now < start { return false }
        if let end, now >= end { return false }
        return true
    }
}
