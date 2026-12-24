import AppKit
import IslandCore

/// Sends Apple events to a running player. Addressing the process instead of the app means
/// that a player which just quit is never started again.
nonisolated enum PlayerRemote {
    enum Command: Equatable {
        case toggle, pause, next, previous
        /// In seconds from the start of the track.
        case seek(Double)
        case shuffle(Bool)
        case repeats(PlayerModes.Repeat)
        /// Only Music lets anybody change this without an account.
        case favorite(Bool)
    }

    enum Permission {
        case allowed, denied, notAsked, notRunning
    }

    enum Failure: Error {
        case notRunning, notAllowed, other
    }

    /// Asks for permission the first time, so call it only after a click. Returns what went wrong, if anything.
    /// Waits for the player away from the main thread.
    @concurrent static func send(_ command: Command, to player: MusicPlayer) async -> Failure? {
        let suite = player == .spotify ? "spfy" : "hook"
        do {
            let event = switch command {
            case .toggle: try event(suite, "PlPs", for: player)
            case .pause: try event(suite, "Paus", for: player)
            case .next: try event(suite, "Next", for: player)
            case .previous: try event(suite, "Prev", for: player)
            case .seek, .shuffle, .repeats, .favorite: try event("core", "setd", for: player)
            }
            if let (object, value) = change(for: command, of: player) {
                event.setParam(object, forKeyword: keyDirectObject)
                event.setParam(value, forKeyword: code("data"))
            }
            // Only the question of macOS may take long. A player that hangs would block the buttons for a minute.
            _ = try reply(to: event, timeout: currentPermission(for: player) == .allowed ? 5 : 60)
            return nil
        } catch {
            return error as? Failure ?? .other
        }
    }

    /// Never asks for permission.
    @concurrent static func artwork(of player: MusicPlayer) async -> Data? {
        guard currentPermission(for: player) == .allowed else { return nil }
        let track = property("pTrk", of: .null())
        switch player {
        case .spotify:
            guard let text = try? get(property("aUrl", of: track), from: player)?.stringValue,
                  let url = URL(string: text), url.scheme == "https",
                  let host = url.host(), host == "scdn.co" || host.hasSuffix(".scdn.co") || host.hasSuffix(".spotifycdn.com"),
                  let (data, response) = try? await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 15)),
                  (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            return data
        case .music:
            let first = specifier(want: "cArt", form: "indx", select: NSAppleEventDescriptor(int32: 1), of: track)
            return try? get(property("pRaw", of: first), from: player)?.data
        }
    }

    /// Never asks for permission.
    @concurrent static func position(of player: MusicPlayer) async -> Double? {
        guard currentPermission(for: player) == .allowed else { return nil }
        return try? get(property("pPos", of: .null()), from: player)?.doubleValue
    }

    /// Never asks for permission. Every question the player does not answer stays open.
    @concurrent static func modes(of player: MusicPlayer) async -> PlayerModes? {
        guard currentPermission(for: player) == .allowed else { return nil }
        let isShuffling = try? get(property(player == .spotify ? "pShu" : "pShE", of: .null()), from: player)?.booleanValue
        switch player {
        case .spotify:
            let repeats = try? get(property("pRep", of: .null()), from: player)?.booleanValue
            return PlayerModes(isShuffling: isShuffling, repeats: repeats.map { $0 ? .all : .off })
        case .music:
            let repeats = try? get(property("pRpt", of: .null()), from: player)?.enumCodeValue
            let isFavorite = try? get(property("pLov", of: property("pTrk", of: .null())), from: player)?.booleanValue
            return PlayerModes(isShuffling: isShuffling, repeats: repeats.flatMap { code in repeatCodes.first { self.code($0.value) == code }?.key }, isFavorite: isFavorite)
        }
    }

    /// The song after this one in its playlist. Never asks for permission.
    /// Only Music tells, and only while it plays a playlist it knows. Spotify keeps its queue to itself.
    @concurrent static func nextSong(of player: MusicPlayer) async -> String? {
        guard player == .music, currentPermission(for: player) == .allowed,
              let index = try? get(property("pidx", of: property("pTrk", of: .null())), from: player)?.int32Value, index > 0 else { return nil }
        let next = specifier(want: "cTrk", form: "indx", select: NSAppleEventDescriptor(int32: index + 1), of: property("pPla", of: .null()))
        guard let title = try? get(property("pnam", of: next), from: player)?.stringValue, !title.isEmpty else { return nil }
        return title
    }

    private static let repeatCodes: [PlayerModes.Repeat: String] = [.off: "kRpO", .one: "kRp1", .all: "kAll"]

    /// What a command sets, and to what. Nothing for the commands that only do something.
    private static func change(for command: Command, of player: MusicPlayer) -> (NSAppleEventDescriptor, NSAppleEventDescriptor)? {
        switch command {
        case .toggle, .pause, .next, .previous: nil
        case .seek(let position): (property("pPos", of: .null()), NSAppleEventDescriptor(double: position))
        case .shuffle(let isOn): (property(player == .spotify ? "pShu" : "pShE", of: .null()), NSAppleEventDescriptor(boolean: isOn))
        case .repeats(let mode) where player == .spotify: (property("pRep", of: .null()), NSAppleEventDescriptor(boolean: mode != .off))
        case .repeats(let mode): (property("pRpt", of: .null()), NSAppleEventDescriptor(enumCode: code(repeatCodes[mode] ?? "kRpO")))
        case .favorite(let isOn): (property("pLov", of: property("pTrk", of: .null())), NSAppleEventDescriptor(boolean: isOn))
        }
    }

    /// Never asks either. macOS only knows the answer while the player runs.
    @concurrent static func permission(for player: MusicPlayer) async -> Permission {
        currentPermission(for: player)
    }

    private static func currentPermission(for player: MusicPlayer) -> Permission {
        guard let target = target(for: player), let descriptor = target.aeDesc else { return .notRunning }
        return switch Int(AEDeterminePermissionToAutomateTarget(descriptor, typeWildCard, typeWildCard, false)) {
        case Int(noErr): .allowed
        case Int(errAEEventNotPermitted): .denied
        case Int(procNotFound): .notRunning
        default: .notAsked
        }
    }

    // MARK: Apple events

    private static func target(for player: MusicPlayer) -> NSAppleEventDescriptor? {
        NSRunningApplication.runningApplications(withBundleIdentifier: player.rawValue).first
            .map { NSAppleEventDescriptor(processIdentifier: $0.processIdentifier) }
    }

    private static func event(_ suite: String, _ id: String, for player: MusicPlayer) throws -> NSAppleEventDescriptor {
        guard let target = target(for: player) else { throw Failure.notRunning }
        return NSAppleEventDescriptor(
            eventClass: code(suite), eventID: code(id), targetDescriptor: target,
            returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID)
        )
    }

    private static func reply(to event: NSAppleEventDescriptor, timeout: TimeInterval) throws -> NSAppleEventDescriptor {
        do {
            return try event.sendEvent(options: [.waitForReply, .neverInteract], timeout: timeout)
        } catch let error as NSError {
            throw error.code == Int(errAEEventNotPermitted) ? Failure.notAllowed : Failure.other
        }
    }

    private static func get(_ object: NSAppleEventDescriptor, from player: MusicPlayer) throws -> NSAppleEventDescriptor? {
        let event = try event("core", "getd", for: player)
        event.setParam(object, forKeyword: keyDirectObject)
        return try reply(to: event, timeout: 5).paramDescriptor(forKeyword: keyDirectObject)
    }

    private static func property(_ name: String, of container: NSAppleEventDescriptor) -> NSAppleEventDescriptor {
        specifier(want: "prop", form: "prop", select: NSAppleEventDescriptor(typeCode: code(name)), of: container)
    }

    private static func specifier(
        want: String, form: String, select: NSAppleEventDescriptor, of container: NSAppleEventDescriptor
    ) -> NSAppleEventDescriptor {
        let record = NSAppleEventDescriptor.record()
        record.setDescriptor(NSAppleEventDescriptor(typeCode: code(want)), forKeyword: code("want"))
        record.setDescriptor(NSAppleEventDescriptor(enumCode: code(form)), forKeyword: code("form"))
        record.setDescriptor(select, forKeyword: code("seld"))
        record.setDescriptor(container, forKeyword: code("from"))
        return record.coerce(toDescriptorType: DescType(typeObjectSpecifier)) ?? record
    }

    private static func code(_ text: String) -> FourCharCode {
        text.utf8.reduce(0) { $0 << 8 | FourCharCode($1) }
    }
}
