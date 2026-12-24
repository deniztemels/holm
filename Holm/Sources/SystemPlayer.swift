import Foundation
import IslandCore
import OSLog

/// Listens to everything macOS shows as "now playing", such as a video in a browser.
/// The reading happens in `NowPlaying.js`, which says why it needs a process of its own.
final class SystemPlayer {
    /// A helper that keeps ending is seldom started after that. The framework behind it may be gone in a later macOS,
    /// but it may also just have had a bad moment.
    private static let attempts = 3

    private let log = Logger(subsystem: "com.deniztemel.Lately", category: "player")
    private var input: FileHandle?

    func updates() -> AsyncStream<SystemPlayback> {
        AsyncStream { continuation in
            let task = Task {
                var failures = 0
                while !Task.isCancelled {
                    let start = ContinuousClock.now
                    await run { continuation.yield($0) }
                    guard !Task.isCancelled else { break }
                    continuation.yield(.playing(nil))
                    // Only quick ends in a row count, not one after days of work.
                    failures = start.duration(to: .now) < .seconds(60) ? failures + 1 : 1
                    log.error("The now playing helper ended, failure \(failures)")
                    try? await Task.sleep(for: .seconds(failures < Self.attempts ? 10 : 1800))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Goes to the app that was on screen, and to nobody if another one plays by now.
    func send(_ command: PlayerRemote.Command, to app: String) {
        let text = switch command {
        case .toggle: "toggle"
        case .pause: "pause"
        case .next: "next"
        case .previous: "previous"
        case .seek(let position): "seek \(position)"
        // Holm only offers these for the players it talks to directly.
        case .shuffle, .repeats, .favorite: "look"
        }
        write("\(app) \(text)")
    }

    /// Something changed, so the helper should not wait for its next look. No app has this name, so nobody gets a command.
    func look() { write("- look") }

    /// Nobody sees what plays, so the helper waits until it is asked to look again.
    func rest() { write("- rest") }

    private func write(_ line: String) { try? input?.write(contentsOf: Data("\(line)\n".utf8)) }

    private func run(_ receive: (SystemPlayback) -> Void) async {
        guard let script = Bundle.main.url(forResource: "NowPlaying", withExtension: "js") else { return }
        let process = Process()
        let output = Pipe()
        let commands = Pipe()
        process.executableURL = URL(filePath: "/usr/bin/osascript")
        process.arguments = ["-l", "JavaScript", script.path(percentEncoded: false)]
        process.standardInput = commands
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        let chunks = AsyncStream<Data> { continuation in
            output.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if data.isEmpty {
                    handle.readabilityHandler = nil
                    continuation.finish()
                } else {
                    continuation.yield(data)
                }
            }
        }
        do { try process.run() } catch { return }
        // Writing to a helper that just ended must not end Holm.
        _ = fcntl(commands.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        input = commands.fileHandleForWriting
        var buffer = Data()
        for await chunk in chunks {
            buffer.append(chunk)
            while let end = buffer.firstIndex(of: 0x0A) {
                if let update = SystemPlayback(line: Data(buffer[..<end])) { receive(update) }
                buffer = Data(buffer[(end + 1)...])
            }
        }
        input = nil
        try? commands.fileHandleForWriting.close()
    }
}
