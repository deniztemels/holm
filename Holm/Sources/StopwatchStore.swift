import Foundation
import IslandCore

@Observable
final class StopwatchStore {
    private static let key = "stopwatch"

    /// Nothing while it stands at zero.
    private(set) var watch: Stopwatch? {
        didSet {
            defaults.set(watch.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.key)
            onChange?(activities)
        }
    }
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        watch = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Stopwatch.self, from: $0) }
    }

    var activities: [Activity] { watch.map { [$0.activity] } ?? [] }

    func toggle() {
        guard let watch else { return self.watch = Stopwatch(startingAt: .now) }
        watch.isPaused ? self.watch?.resume(at: .now) : self.watch?.pause(at: .now)
    }

    func endLap() { watch?.endLap(at: .now) }
    func reset() { watch = nil }

    #if DEBUG
    func show(_ watch: Stopwatch?) { self.watch = watch }
    #endif
}
