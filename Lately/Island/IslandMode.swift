enum IslandMode: Equatable {
    case idle
    case event(IslandEvent)
    case expanded

    var isOpen: Bool {
        switch self {
        case .idle, .event: false
        case .expanded: true
        }
    }
}
