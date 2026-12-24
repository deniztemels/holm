import IslandCore

/// What there is to see right now. Everything here follows from the state and changes nothing.
extension IslandModel {
    /// The one thing the island talks about while it is not open.
    var focus: Activity? {
        switch phase {
        case .announcement: announced ?? activities.first
        case .closed where pointsAtSecond, .peek where pointsAtSecond: second ?? activities.first
        default: activities.first
        }
    }

    /// Sits in the bubble beside the closed island. That the Mac stays awake is not worth one.
    var second: Activity? { activities.count > 1 && activities[1].kind != .awake ? activities[1] : nil }

    /// The most important thing without a page of its own. The player leaves it one line.
    var homeless: Activity? {
        activities.first { $0.kind.screen.map { !$0.isPage } ?? true }
    }

    var pages: [IslandScreen] {
        IslandScreen.pages.filter { $0 != .calendar || preferences.shows(.calendar) }
    }

    /// What goes on behind the tab of a page.
    func news(on page: IslandScreen) -> Activity? {
        activities.first { $0.kind != .music && $0.kind.screen == page }
    }

    var showsPages: Bool { isOpen && screen.isPage }

    var showsPlayer: Bool { music.state != nil && preferences.shows(.music) && (callsPlayer || preferences.home.shown.contains(.music)) }

    var showsLyrics: Bool { preferences.showsLyrics && preferences.shows(.music) }

    /// The song whose words can be seen right now, and nothing while they cannot.
    var trackForLyrics: LyricsStore.Track? {
        guard isOpen, showsLyrics, screen == .lyrics || (screen == .home && showsPlayer) else { return nil }
        return LyricsStore.track(of: music.state)
    }

    /// The cover is one view that travels between all sizes of the island.
    var showsCover: Bool {
        switch phase {
        case .closed: lock == nil && activities.prefix(2).contains { $0.kind == .music }
        case .announcement, .peek: focus?.kind == .music && shownLevel == nil
        case .receiving: false
        case .open: screen == .lyrics ? music.state != nil : mounted.contains(.home) && showsPlayer
        }
    }
}
