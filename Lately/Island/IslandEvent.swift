/// Short-lived announcements that briefly widen the island.
enum IslandEvent: String, CaseIterable {
    case trackChanged
    case fileDownloaded
    case volumeChanged
    case focusEnabled
    case processorBusy

    var menuTitle: String {
        switch self {
        case .trackChanged: "Track Changed"
        case .fileDownloaded: "File Downloaded"
        case .volumeChanged: "Volume Changed"
        case .focusEnabled: "Focus Enabled"
        case .processorBusy: "Processor Busy"
        }
    }
}
