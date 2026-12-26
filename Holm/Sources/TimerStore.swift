import Foundation
import IslandCore
import SwiftUI

@Observable
final class TimerStore {
    private static let key = "timer"
    private static let pomodoroKey = "pomodoro"
    private static let minutesKey = "timerMinutes"

    private(set) var timer: CountdownTimer? {
        didSet {
            save()
            onChange?(activities)
        }
    }
    /// Set while the timer belongs to a pomodoro. Always changed before `timer`, which publishes both.
    private(set) var pomodoro: Pomodoro?
    /// Chosen on the ruler. It is there again the next time.
    var customMinutes = 15 {
        didSet {
            let allowed = customMinutes.clamped(to: CountdownTimer.allowedMinutes)
            if allowed != customMinutes { return customMinutes = allowed }
            if customMinutes != oldValue { defaults.set(customMinutes, forKey: Self.minutesKey) }
        }
    }
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let minutes = defaults.object(forKey: Self.minutesKey) as? Int { customMinutes = minutes.clamped(to: CountdownTimer.allowedMinutes) }
        guard let data = defaults.data(forKey: Self.key),
              let saved = try? JSONDecoder().decode(CountdownTimer.self, from: data) else { return }
        // First, because setting the timer saves both, even here. The other way around the rounds are lost with every launch.
        pomodoro = defaults.data(forKey: Self.pomodoroKey).flatMap { try? JSONDecoder().decode(Pomodoro.self, from: $0) }
        timer = saved
    }

    var activities: [Activity] { timer?.activities(in: pomodoro) ?? [] }
    var color: Color { pomodoro?.phase.color ?? .islandTimer }

    func start(minutes: Int) {
        pomodoro = nil
        timer = CountdownTimer(minutes: minutes, startingAt: .now)
    }

    func start(_ plan: Pomodoro.Plan) {
        let pomodoro = Pomodoro(plan: plan)
        self.pomodoro = pomodoro
        timer = CountdownTimer(minutes: pomodoro.minutes, startingAt: .now)
    }

    /// Also skips the rest of a phase that still runs.
    func startNextPhase() {
        guard var pomodoro else { return }
        pomodoro.advance()
        self.pomodoro = pomodoro
        timer = CountdownTimer(minutes: pomodoro.minutes, startingAt: .now)
    }

    func toggle() { timer?.isPaused == true ? resume() : pause() }
    func pause() { timer?.pause(at: .now) }
    func resume() { timer?.resume(at: .now) }
    func extend() { timer?.extend(byMinutes: 5, at: .now) }
    func stop() {
        pomodoro = nil
        timer = nil
    }

    private func save() {
        defaults.set(timer.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.key)
        defaults.set(pomodoro.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.pomodoroKey)
    }

    #if DEBUG
    func show(_ timer: CountdownTimer, _ pomodoro: Pomodoro? = nil) {
        self.pomodoro = pomodoro
        self.timer = timer
    }
    #endif
}
