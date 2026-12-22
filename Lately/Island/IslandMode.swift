enum IslandMode: Equatable {
    case idle
    case event(IslandEvent)
    case expanded
    case detail(IslandDetail)

    var isOpen: Bool {
        switch self {
        case .idle, .event: false
        case .expanded, .detail: true
        }
    }
}
