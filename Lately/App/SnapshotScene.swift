#if DEBUG
import Foundation
import IslandCore

/// One state of the island worth a picture.
struct SnapshotScene {
    enum State { case closed, peek, announcement, open(IslandScreen) }

    enum Key: UInt16 {
        case tab = 48, down = 125, up = 126, right = 124, left = 123, escape = 53, enter = 36, space = 49

        var characters: String {
            switch self {
            case .tab: "\t"
            case .down: "\u{F701}"
            case .up: "\u{F700}"
            case .right: "\u{F703}"
            case .left: "\u{F702}"
            case .escape: "\u{1B}"
            case .enter: "\r"
            case .space: " "
            }
        }
    }

    /// Outside every hover area.
    static let away = CGPoint(x: -10_000, y: -10_000)

    var name: String
    var activities: [Activity] = []
    var state = State.closed
    /// Typed into the panel once it is open.
    var keys: [Key] = []

    func prepare(_ model: IslandModel) {
        model.close()
        model.publish([], from: "mock")
        model.publish(activities, from: "mock")
        switch state {
        case .closed, .peek: model.close()
        case .announcement: break
        case .open(let screen): model.open(screen)
        }
    }

    static let all: [SnapshotScene] = [
        SnapshotScene(name: "quiet"),
        SnapshotScene(name: "quiet-peek", state: .peek),
        SnapshotScene(name: "timer", activities: [MockData.timer, MockData.music]),
        SnapshotScene(name: "event", activities: [MockData.event]),
        SnapshotScene(name: "music", activities: [MockData.music]),
        SnapshotScene(name: "timer-peek", activities: [MockData.timer], state: .peek),
        SnapshotScene(name: "event-peek", activities: [MockData.event, MockData.music], state: .peek),
        SnapshotScene(name: "agent-announcement", activities: [MockData.agent], state: .announcement),
        SnapshotScene(name: "home", activities: [MockData.event, MockData.timer, MockData.music], state: .open(.home)),
        SnapshotScene(name: "home-empty", state: .open(.home)),
        SnapshotScene(name: "key-tab", activities: [MockData.event, MockData.timer, MockData.music], state: .open(.home), keys: [.tab]),
        SnapshotScene(name: "key-down", activities: [MockData.event, MockData.timer, MockData.music], state: .open(.home), keys: [.tab, .down, .down]),
        SnapshotScene(name: "key-up", activities: [MockData.event, MockData.timer, MockData.music], state: .open(.home), keys: [.tab, .down, .down, .up]),
        SnapshotScene(name: "key-escape", activities: [MockData.timer], state: .open(.home), keys: [.escape])
    ]
}
#endif
