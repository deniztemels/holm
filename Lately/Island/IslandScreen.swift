import IslandCore

/// What the open panel shows.
enum IslandScreen: Int {
    // The pages in the order they lie side by side, then the screens below them.
    case home
    case timer
    case calendar
    case shelf
    case tools
    case sound
    case system
    case welcome

    /// The screens side by side. All others lie one level deeper.
    static let pages: [IslandScreen] = [.home, .timer, .calendar, .shelf, .tools]

    var isPage: Bool { Self.pages.contains(self) }

    var title: String {
        switch self {
        case .home: "Now"
        case .calendar: "Calendar"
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
        case .timerRunning, .breakRunning, .timerFinished: .timer
        case .batteryCritical, .systemStrained: .system
        case .music: .home
        case .eventSoon: .calendar
        case .agentWaiting, .agentRunning, .agentFinished: nil
        }
    }
}
