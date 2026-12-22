/// What the open panel shows.
enum IslandScreen: Hashable {
    case home
    case timer

    var title: String {
        switch self {
        case .home: "Lately"
        case .timer: "Timer"
        }
    }
}
