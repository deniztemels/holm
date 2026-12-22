enum IslandDetail: Equatable, CaseIterable {
    case wifi
    case weather
    case sound
    case system
    case files

    var title: String {
        switch self {
        case .wifi: "Wi-Fi"
        case .weather: "Weather"
        case .sound: "Sound"
        case .system: "System"
        case .files: "Recent Files"
        }
    }

    var height: Double {
        switch self {
        case .wifi, .files: 222
        case .weather: 184
        case .sound: 224
        case .system: 224
        }
    }
}
