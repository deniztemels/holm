import IslandCore

/// What the open panel shows.
enum IslandScreen: Int {
    // The pages in the order they lie side by side, then the screens below them.
    case home
    case timer
    case calendar
    case shelf
    case controls
    case edit
    case welcome

    /// The screens side by side. All others lie one level deeper.
    static let pages: [IslandScreen] = [.home, .timer, .calendar, .shelf, .controls]

    var isPage: Bool { Self.pages.contains(self) }

    var title: String {
        switch self {
        case .home: "Now"
        case .calendar: "Calendar"
        case .shelf: "Shelf"
        case .controls: "Controls"
        case .timer: "Timer"
        case .edit: "Edit Now"
        case .welcome: "Welcome to Lately"
        }
    }
}

extension Activity.Kind {
    /// The screen that explains an activity.
    var screen: IslandScreen? {
        switch self {
        case .timerRunning, .breakRunning, .timerFinished: .timer
        case .batteryCritical, .systemStrained: .controls
        case .music: .home
        case .eventSoon: .calendar
        case .powerConnected, .outputConnected: .controls
        case .agentWaiting, .agentRunning, .agentFinished: nil
        }
    }
}
