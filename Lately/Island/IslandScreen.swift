import IslandCore

/// What the open panel shows.
enum IslandScreen: Int {
    case home
    case today
    case shelf
    case tools
    case timer
    case sound
    case system
    case welcome

    /// The screens side by side. All others lie one level deeper.
    static let pages: [IslandScreen] = [.home, .today, .shelf, .tools]

    var isPage: Bool { Self.pages.contains(self) }

    var title: String {
        switch self {
        case .home: "Now"
        case .today: "Today"
        case .shelf: "Shelf"
        case .tools: "Tools"
        case .timer: "Timer"
        case .sound: "Sound"
        case .system: "System"
        case .welcome: "Welcome to Lately"
        }
    }
}

extension Activity.Kind {
    /// The screen that explains an activity.
    var screen: IslandScreen? {
        switch self {
        case .timerRunning, .timerFinished: .timer
        case .batteryCritical, .systemStrained: .system
        case .music: .sound
        case .eventSoon, .agentWaiting, .agentRunning, .agentFinished: nil
        }
    }
}
