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
        case .wifi: 292
        case .weather: 258
        case .sound: 296
        case .system: 326
        case .files: 292
        }
    }
}
