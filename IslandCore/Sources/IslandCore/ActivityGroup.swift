/// Kinds that the user turns on and off together.
public enum ActivityGroup: String, CaseIterable, Codable, Sendable {
    case agents, timer, calendar, system, microphone, music, devices, internet, downloads

    public init(_ kind: Activity.Kind) {
        self = switch kind {
        case .agentWaiting, .agentRunning, .agentFinished: .agents
        case .timerFinished, .timerRunning, .breakRunning, .stopwatch, .stay: .timer
        case .eventSoon, .reminderDue: .calendar
        case .batteryCritical, .batteryLow, .systemStrained, .awake: .system
        case .camera, .microphone: .microphone
        case .music: .music
        case .powerConnected, .outputConnected, .screenshotTaken, .diskConnected, .diskEjected: .devices
        case .connectionLost, .connectionBack: .internet
        case .downloading, .downloadFinished: .downloads
        }
    }

    public static func kinds(in groups: Set<ActivityGroup>) -> Set<Activity.Kind> {
        Set(Activity.Kind.allCases.filter { groups.contains(ActivityGroup($0)) })
    }
}
