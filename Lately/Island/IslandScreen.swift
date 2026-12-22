import IslandCore

/// What the open panel shows.
enum IslandScreen: Hashable {
    case home
    case timer
    case shelf
    case sound
    case system
    case welcome

    var title: String {
        switch self {
        case .home: "Lately"
        case .timer: "Timer"
        case .shelf: "Shelf"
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
