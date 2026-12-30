import Foundation
import IslandCore

@Observable
final class Preferences {
    enum FullScreen: String, CaseIterable { case never, important, always }

    /// Stable identifier of the screen to use. Nothing means the one with the menu bar.
    var screen: String? {
        didSet {
            defaults.set(screen, forKey: Key.screen)
            onChange?()
        }
    }
    var fullScreen: FullScreen {
        didSet {
            defaults.set(fullScreen.rawValue, forKey: Key.fullScreen)
            onChange?()
        }
    }
    var hoverAction: HoverMachine.Action {
        didSet {
            defaults.set(hoverAction.rawValue, forKey: Key.hoverAction)
            onChange?()
        }
    }
    private(set) var hiddenGroups: Set<ActivityGroup> {
        didSet {
            defaults.set(hiddenGroups.map(\.rawValue).sorted(), forKey: Key.hiddenGroups)
            onChange?()
        }
    }
    /// Two fingers on the closed island change the track and the volume.
    var usesGestures: Bool {
        didSet { defaults.set(usesGestures, forKey: Key.usesGestures) }
    }
    /// The island shows the volume whenever it changes, not only for a swipe.
    var showsVolume: Bool {
        didSet {
            defaults.set(showsVolume, forKey: Key.showsVolume)
            onChange?()
        }
    }
    var showsBrightness: Bool {
        didSet {
            defaults.set(showsBrightness, forKey: Key.showsBrightness)
            onChange?()
        }
    }
    /// The keys for volume and brightness go to Holm, so macOS has nothing to show.
    var hidesSystemLevels: Bool {
        didSet {
            defaults.set(hidesSystemLevels, forKey: Key.hidesSystemLevels)
            onChange?()
        }
    }
    /// A small lock opens in the island after the Mac was unlocked.
    var showsUnlocking: Bool {
        didSet { defaults.set(showsUnlocking, forKey: Key.showsUnlocking) }
    }
    /// The song and its buttons while the Mac is locked. Anybody can press them, so somebody has to want it.
    var showsLockScreenPlayer: Bool {
        didSet { defaults.set(showsLockScreenPlayer, forKey: Key.showsLockScreenPlayer) }
    }
    /// Words of the current song. They come from the internet, so somebody has to want them.
    var showsLyrics: Bool {
        didSet { defaults.set(showsLyrics, forKey: Key.showsLyrics) }
    }
    /// The waves move with the real sound. macOS asks for it, so somebody has to want it.
    var followsSound: Bool {
        didSet { defaults.set(followsSound, forKey: Key.followsSound) }
    }
    /// What was copied is kept for a while.
    var keepsClipboard: Bool {
        didSet { defaults.set(keepsClipboard, forKey: Key.keepsClipboard) }
    }
    /// New screenshots turn up on the shelf.
    var collectsScreenshots: Bool {
        didSet { defaults.set(collectsScreenshots, forKey: Key.collectsScreenshots) }
    }
    /// Progress and end of downloads. macOS asks for the folder, so somebody has to want it.
    var showsDownloads: Bool {
        didSet { defaults.set(showsDownloads, forKey: Key.showsDownloads) }
    }
    /// A soft sound when a timer or a phase is over.
    var playsSound: Bool {
        didSet { defaults.set(playsSound, forKey: Key.playsSound) }
    }
    /// The apps that were chosen the last time somebody wanted to stay in a few.
    var stayApps: [Stay.App] {
        didSet { defaults.set(try? JSONEncoder().encode(stayApps), forKey: Key.stayApps) }
    }
    /// What the Now page shows.
    var home: HomeList {
        didSet { defaults.set(home.names, forKey: Key.home) }
    }
    var hasSeenWelcome: Bool {
        didSet { defaults.set(hasSeenWelcome, forKey: Key.hasSeenWelcome) }
    }
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    private enum Key {
        static let hoverAction = "hoverAction"
        static let hiddenGroups = "hiddenActivities"
        static let screen = "screen"
        static let fullScreen = "fullScreen"
        static let usesGestures = "usesGestures"
        static let playsSound = "playsSound"
        static let showsVolume = "showsVolume"
        static let showsBrightness = "showsBrightness"
        static let showsUnlocking = "showsUnlocking"
        static let showsLyrics = "showsLyrics"
        static let followsSound = "followsSound"
        static let showsLockScreenPlayer = "showsLockScreenPlayer"
        static let keepsClipboard = "keepsClipboard"
        static let collectsScreenshots = "collectsScreenshots"
        static let showsDownloads = "showsDownloads"
        static let hidesSystemLevels = "hidesSystemVolume"
        static let home = "nowPage"
        static let stayApps = "stayApps"
        static let hasSeenWelcome = "hasSeenWelcome"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hoverAction = defaults.string(forKey: Key.hoverAction).flatMap(HoverMachine.Action.init) ?? .peek
        hiddenGroups = Set((defaults.stringArray(forKey: Key.hiddenGroups) ?? []).compactMap(ActivityGroup.init))
        home = defaults.stringArray(forKey: Key.home).map(HomeList.init(names:)) ?? .standard
        stayApps = defaults.data(forKey: Key.stayApps).flatMap { try? JSONDecoder().decode([Stay.App].self, from: $0) } ?? []
        screen = defaults.string(forKey: Key.screen)
        fullScreen = defaults.string(forKey: Key.fullScreen).flatMap(FullScreen.init) ?? .never
        usesGestures = defaults.object(forKey: Key.usesGestures) as? Bool ?? true
        playsSound = defaults.bool(forKey: Key.playsSound)
        showsVolume = defaults.object(forKey: Key.showsVolume) as? Bool ?? true
        showsBrightness = defaults.object(forKey: Key.showsBrightness) as? Bool ?? true
        hidesSystemLevels = defaults.bool(forKey: Key.hidesSystemLevels)
        showsUnlocking = defaults.object(forKey: Key.showsUnlocking) as? Bool ?? true
        showsLyrics = defaults.bool(forKey: Key.showsLyrics)
        followsSound = defaults.bool(forKey: Key.followsSound)
        showsLockScreenPlayer = defaults.bool(forKey: Key.showsLockScreenPlayer)
        keepsClipboard = defaults.bool(forKey: Key.keepsClipboard)
        collectsScreenshots = defaults.bool(forKey: Key.collectsScreenshots)
        showsDownloads = defaults.bool(forKey: Key.showsDownloads)
        hasSeenWelcome = defaults.bool(forKey: Key.hasSeenWelcome)
    }

    func shows(_ group: ActivityGroup) -> Bool { !hiddenGroups.contains(group) }

    func setShows(_ shows: Bool, _ group: ActivityGroup) {
        if shows { hiddenGroups.remove(group) } else { hiddenGroups.insert(group) }
    }
}
