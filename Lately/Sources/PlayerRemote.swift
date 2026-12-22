import AppKit
import IslandCore

/// Sends Apple events to a running player. Addressing the process instead of the app means
/// that a player which just quit is never started again.
nonisolated enum PlayerRemote {
    enum Command: Equatable {
        case toggle, next, previous
        /// In seconds from the start of the track.
        case seek(Double)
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
            case .next: try event(suite, "Next", for: player)
            case .previous: try event(suite, "Prev", for: player)
            case .seek: try event("core", "setd", for: player)
            }
            if case .seek(let position) = command {
                event.setParam(property("pPos", of: .null()), forKeyword: keyDirectObject)
                event.setParam(NSAppleEventDescriptor(double: position), forKeyword: code("data"))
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
