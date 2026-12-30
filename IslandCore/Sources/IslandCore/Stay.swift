import Foundation

/// The few apps that somebody wants to stay in while a focus runs.
public struct Stay: Equatable, Sendable {
    public struct App: Codable, Equatable, Sendable {
        /// The bundle identifier.
        public let id: String
        public let name: String
        /// Has windows and a place in the Dock. The others belong to macOS, like the question for a password, and may always come forward.
        public let isRegular: Bool

        public init(id: String, name: String, isRegular: Bool = true) {
            self.id = id
            self.name = name
            self.isRegular = isRegular
        }
    }

    public enum Answer: Equatable, Sendable {
        case nothing, comeBack
        /// Another app keeps pushing itself forward. Two apps that fight over the screen are worse than no stay at all.
        case giveUp
    }

    /// Nobody changes the app this often by hand.
    static let limit = 10
    static let span = 5.0

    public let apps: [App]
    /// Where somebody was last, and is brought back to.
    public private(set) var current: App
    private var returns: [Date] = []

    /// Nothing without an app.
    public init?(in apps: [App]) {
        guard let first = apps.first else { return nil }
        self.apps = apps
        current = first
    }

    /// The best place to come back to first.
    public var order: [App] { [current] + apps.filter { $0.id != current.id } }

    public mutating func answer(to front: App, at now: Date) -> Answer {
        guard front.isRegular else { return .nothing }
        if let app = apps.first(where: { $0.id == front.id }) {
            current = app
            return .nothing
        }
        returns.removeAll { now.timeIntervalSince($0) > Self.span }
        guard returns.count < Self.limit else { return .giveUp }
        returns.append(now)
        return .comeBack
    }
}
