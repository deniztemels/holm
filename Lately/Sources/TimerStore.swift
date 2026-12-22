import Foundation
import IslandCore

@Observable
final class TimerStore {
    static let presets = [5, 25, 50]
    private static let key = "timer"

    private(set) var timer: CountdownTimer? {
        didSet {
            save()
            onChange?(timer?.activities() ?? [])
        }
    }
    var customMinutes = 15 {
        didSet {
            let range = CountdownTimer.allowedMinutes
            if !range.contains(customMinutes) { customMinutes = min(max(customMinutes, range.lowerBound), range.upperBound) }
        }
    }
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key) {
            timer = try? JSONDecoder().decode(CountdownTimer.self, from: data)
        }
    }

    func start(minutes: Int) { timer = CountdownTimer(minutes: minutes, startingAt: .now) }
    func pause() { timer?.pause(at: .now) }
    func resume() { timer?.resume(at: .now) }
    func extend() { timer?.extend(byMinutes: 5, at: .now) }
    func stop() { timer = nil }

    private func save() {
        defaults.set(timer.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.key)
    }
}
