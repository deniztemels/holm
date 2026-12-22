/// What the open panel shows.
enum IslandScreen: Hashable {
    case home
    case timer
    case shelf

    var title: String {
        switch self {
        case .home: "Lately"
        case .timer: "Timer"
        case .shelf: "Shelf"
        }
    }
}
