import IslandCore

/// What there is to see right now. Everything here follows from the state and changes nothing.
extension IslandModel {
    /// The one thing the island talks about while it is not open.
    var focus: Activity? {
        switch phase {
        case .announcement: announced ?? main
        case .closed where pointsAtSecond, .peek where pointsAtSecond: second ?? main
        default: main
        }
    }

    /// The battery is one view that moves aside when the island grows.
    var showsBattery: Bool {
        (phase == .announcement || phase == .peek) && shownLevel == nil && focus?.kind.isBattery == true
    }

    /// There is no room for words yet.
    var isBatteryAlone: Bool { phase == .announcement && isBatteryEarly && showsBattery }

    private var main: Activity? { resting.first ?? activities.first }

    /// What the closed island shows.
    var resting: [Activity] { ActivityBoard.resting(activities) }

    /// Sits in the bubble beside the closed island.
    var second: Activity? { resting.dropFirst().first }

    /// The most important thing that neither has a page of its own nor stays in the closed island. The player leaves it one line.
    var homeless: Activity? {
        activities.first { activity in
            if activity.kind == .eventSoon, preferences.home.shown.contains(.event) { return false }
            return activity.kind.isOnlyAnnounced || activity.kind.screen.map { !$0.isPage } ?? true
        }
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

    /// Text that stands on the glass and not on the black above it needs glass that is a little darker.
    var ground: IslandGlass.Ground {
        guard isOpen else { return .clear }
        return switch screen {
        // Rows like those of the clipboard.
        case .timer where timer.timer == nil && timer.mode == .stay: .calm
        case .lyrics, .calendar, .quickEntry, .timer, .translation: .reading
        // Its words are few and large, so the window behind may shine through.
        case .home where homeless != nil || timer.timer != nil || stopwatch.watch != nil || hasWords || hadWords || (showsPlayer && music.isBlocked): .calm
        case .clipboard: .calm
        default: .clear
        }
    }

    var showsLyrics: Bool { preferences.showsLyrics && preferences.shows(.music) }

    /// The song whose words can be seen right now, and nothing while they cannot.
    var trackForLyrics: LyricsStore.Track? {
        guard isOpen, showsLyrics, screen == .lyrics || (screen == .home && showsPlayer) else { return nil }
        return LyricsStore.track(of: music.state)
    }

    var hasWords: Bool { lyrics.lyrics(for: trackForLyrics) != nil }

    /// The cover is one view that travels between all sizes of the island.
    var showsCover: Bool {
        switch phase {
        case .closed: lock == nil && (resting.first?.kind == .music || (notch == nil && second?.kind == .music))
        case .announcement, .peek: focus?.kind == .music && shownLevel == nil
        case .receiving: false
        case .open: screen == .lyrics ? music.state != nil : mounted.contains(.home) && showsPlayer
        }
    }
}
