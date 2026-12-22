/// What the open panel shows.
enum IslandScreen: Equatable {
    case home

    var title: String {
        switch self {
        case .home: "Lately"
        }
    }
}
