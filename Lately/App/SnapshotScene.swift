#if DEBUG
import Foundation

/// One state of the island worth a picture.
struct SnapshotScene {
    /// Outside every hover area.
    static let away = CGPoint(x: -10_000, y: -10_000)

    var name: String
    var prepare: @MainActor (IslandModel, IslandController) -> Void

    static func reset(_ model: IslandModel, _ controller: IslandController) {
        controller.simulatedPointer = away
        model.collapse()
    }

    static let all: [SnapshotScene] = [
        SnapshotScene(name: "idle", prepare: reset),
        SnapshotScene(name: "event") { model, _ in model.present(.trackChanged) },
        SnapshotScene(name: "volume") { model, _ in model.present(.volumeChanged) },
        SnapshotScene(name: "expanded") { model, _ in model.expand() },
        SnapshotScene(name: "sound") { model, _ in model.show(.sound) },
        SnapshotScene(name: "system") { model, _ in model.show(.system) }
    ]
}
#endif
