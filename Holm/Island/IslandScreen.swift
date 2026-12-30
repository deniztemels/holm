import IslandCore

/// What the open panel shows.
enum IslandScreen: Int {
    // The pages in the order they lie side by side, then the screens below them.
    case home
    case timer
    case calendar
    case shelf
    case clipboard
    case controls
    case edit
    case welcome
    case lyrics
    case quickEntry
    case translation

    /// The screens side by side. All others lie one level deeper.
    static let pages: [IslandScreen] = [.home, .timer, .calendar, .shelf, .clipboard, .controls]

    var isPage: Bool { Self.pages.contains(self) }

    var title: String {
        switch self {
        case .home: "Now"
        case .calendar: "Calendar"
        case .shelf: "Shelf"
        case .clipboard: "Clipboard"
        case .controls: "Controls"
        case .timer: "Timer"
        case .edit: "Edit Now"
        case .welcome: "Welcome to Holm"
        case .lyrics: "Lyrics"
        case .quickEntry: "New"
        case .translation: "Translation"
        }
    }
}

extension Activity.Kind {
    /// The screen that explains an activity.
    var screen: IslandScreen? {
        switch self {
        case .timerRunning, .breakRunning, .timerFinished, .stopwatch: .timer
        case .batteryCritical, .systemStrained: .controls
        case .music: .home
        case .eventSoon, .reminderDue: .calendar
        case .powerConnected, .batteryLow, .outputConnected: .controls
        case .screenshotTaken: .shelf
        case .agentWaiting, .agentRunning, .agentFinished, .camera, .microphone, .awake, .downloading, .downloadFinished, .connectionLost, .connectionBack, .diskConnected, .diskEjected, .stay: nil
        }
    }
}
