import Foundation

/// What `Integrations/holm-hook.sh` writes about one Claude Code session.
public struct AgentRecord: Equatable, Sendable {
    public enum State: String, Codable, Sendable {
        case running
        case waiting
        case finished
    }

    /// Longer than any record the script writes.
    public static let maximumSize = 4096
    /// A session that was killed never says so. After this time its record is not believed anymore.
    static let runningLifetime: TimeInterval = 30 * 60
    static let waitingLifetime: TimeInterval = 8 * 3600
    static let finishedLifetime: TimeInterval = 10 * 60
    /// From 1970 to 2100. Any other time is damage, and a very large one would not even fit into a whole number.
    private static let times = 0.0...4_102_444_800

    public var session: String
    public var state: State
    public var folder: String
    public var updated: Date

    public init(session: String, state: State, folder: String, updated: Date) {
        self.session = session
        self.state = state
        self.folder = folder
        self.updated = updated
    }

    /// Returns nothing for damaged files. Other programs can write to the folder too.
    public init?(session: String, data: Data) {
        struct Content: Decodable {
            var state: State
            var folder: String
            var updated: Double
        }
        guard data.count <= Self.maximumSize,
              let content = try? JSONDecoder().decode(Content.self, from: data), Self.times.contains(content.updated) else { return nil }
        let folder = String(content.folder.filter { !$0.isNewline && $0.unicodeScalars.allSatisfy { $0.value >= 32 } }.prefix(80))
        self.init(session: session, state: content.state, folder: folder, updated: Date(timeIntervalSince1970: content.updated))
    }

    public var activity: Activity {
        // The time is part of the identifier, so every new question is announced.
        let id = "agent-\(session)-\(state.rawValue)-\(Int(updated.timeIntervalSince1970))"
        switch state {
        case .waiting:
            return Activity(
                id: id, kind: .agentWaiting, title: "Claude needs you", detail: folder, badge: "Waiting",
                start: updated, end: updated + Self.waitingLifetime
            )
        case .running:
            // One identifier for the whole turn. Every tool call updates the record, and none of that is news.
            return Activity(
                id: "agent-\(session)", kind: .agentRunning, title: "Claude is working", detail: folder, badge: "Working",
                end: updated + Self.runningLifetime
            )
        case .finished:
            return Activity(
                id: id, kind: .agentFinished, title: "Claude is done", detail: folder, badge: "Done",
                start: updated, end: updated + Self.finishedLifetime
            )
        }
    }
}
