import Foundation
import IslandCore
import SwiftUI

@Observable
final class TimerStore {
    private static let key = "timer"
    private static let pomodoroKey = "pomodoro"
    private static let minutesKey = "timerMinutes"
    private static let planKey = "pomodoroPlan"
    private static let modeKey = "timerMode"
    private static let roundsKey = "stayRounds"

    /// What the page of a new timer shows.
    enum Mode: String, CaseIterable { case timer = "Timer", pomodoro = "Pomodoro", stay = "Stay", stopwatch = "Stopwatch" }

    private(set) var timer: CountdownTimer? {
        didSet {
            save()
            onChange?(activities)
        }
    }
    /// Set while the timer belongs to a pomodoro. Always changed before `timer`, which publishes both.
    private(set) var pomodoro: Pomodoro?
    /// The apps somebody stays in during every focus. Changed before `timer` as well, and gone when Holm quits, so there is always a way out.
    private(set) var stay: Stay?
    /// Chosen on the ruler. It is there again the next time.
    var customMinutes = 15 {
        didSet {
            let allowed = customMinutes.clamped(to: CountdownTimer.allowedMinutes)
            if allowed != customMinutes { return customMinutes = allowed }
            if customMinutes != oldValue { defaults.set(customMinutes, forKey: Self.minutesKey) }
        }
    }
    /// The lengths for the next pomodoro.
    var plan = Pomodoro.Plan.classic {
        didSet { if plan != oldValue { defaults.set(try? JSONEncoder().encode(plan), forKey: Self.planKey) } }
    }
    var mode = Mode.timer {
        didSet { if mode != oldValue { defaults.set(mode.rawValue, forKey: Self.modeKey) } }
    }
    /// Staying in apps lasts for the rounds of a pomodoro, or for one timer.
    var staysForRounds = true {
        didSet { if staysForRounds != oldValue { defaults.set(staysForRounds, forKey: Self.roundsKey) } }
    }
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    /// The user started a timer or the next phase.
    @ObservationIgnored var onStart: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let minutes = defaults.object(forKey: Self.minutesKey) as? Int { customMinutes = minutes.clamped(to: CountdownTimer.allowedMinutes) }
        if let saved = defaults.data(forKey: Self.planKey).flatMap({ try? JSONDecoder().decode(Pomodoro.Plan.self, from: $0) }) { plan = saved }
        if let saved = defaults.string(forKey: Self.modeKey).flatMap(Mode.init) { mode = saved }
        if let saved = defaults.object(forKey: Self.roundsKey) as? Bool { staysForRounds = saved }
        guard let data = defaults.data(forKey: Self.key),
              let saved = try? JSONDecoder().decode(CountdownTimer.self, from: data) else { return }
        // First, because setting the timer saves both, even here. The other way around the rounds are lost with every launch.
        pomodoro = defaults.data(forKey: Self.pomodoroKey).flatMap { try? JSONDecoder().decode(Pomodoro.self, from: $0) }
        timer = saved
    }

    var activities: [Activity] {
        (timer?.activities(in: pomodoro) ?? []).map {
            var activity = $0
            activity.isStay = stay != nil && activity.kind == .timerRunning
            return activity
        }
    }
    var color: Color {
        if stay != nil, pomodoro?.phase.isBreak != true { return .islandStay }
        return pomodoro?.phase.color ?? .islandTimer
    }

    func start(minutes: Int) {
        stay = nil
        beginTimer(minutes: minutes)
    }

    private func beginTimer(minutes: Int) {
        pomodoro = nil
        timer = CountdownTimer(minutes: minutes, startingAt: .now)
        onStart?()
    }

    func startPomodoro() {
        stay = nil
        beginPomodoro()
    }

    private func beginPomodoro() {
        let pomodoro = Pomodoro(plan: plan)
        self.pomodoro = pomodoro
        timer = CountdownTimer(minutes: pomodoro.minutes, startingAt: .now)
        onStart?()
    }

    /// Also skips the rest of a phase that still runs.
    func startNextPhase() {
        guard var pomodoro else { return }
        pomodoro.advance()
        self.pomodoro = pomodoro
        timer = CountdownTimer(minutes: pomodoro.minutes, startingAt: .now)
        onStart?()
    }

    /// Answers the end of a phase. The button is still there for a moment afterwards, and a second click must not skip what the first one began.
    func startOfferedPhase() {
        guard timer?.isFinished(at: .now) == true else { return }
        startNextPhase()
    }

    func toggle() { timer?.isPaused == true ? resume() : pause() }
    func pause() { timer?.pause(at: .now) }
    func resume() { timer?.resume(at: .now) }
    func extend() { timer?.extend(byMinutes: 5, at: .now) }
    func stop() {
        stay = nil
        pomodoro = nil
        timer = nil
    }

    // MARK: Staying in one app

    /// The same lengths as on the pages of the timer and the pomodoro.
    var stayMinutes: Int { staysForRounds ? plan.focus : customMinutes }

    /// On to the next multiple, so 44 becomes 45 and not 49.
    func changeStay(by step: Int) {
        let next = MinuteRuler.step(from: stayMinutes, by: step)
        if staysForRounds { plan[.focus] = next } else { customMinutes = next }
    }

    /// Only while a focus or a timer runs. A break and a pause are free.
    var holdsApp: Bool {
        guard stay != nil, let timer else { return false }
        return pomodoro?.phase.isBreak != true && !timer.isPaused && !timer.isFinished(at: .now)
    }

    func start(in apps: [Stay.App]) {
        guard let stay = Stay(in: apps) else { return }
        self.stay = stay
        if staysForRounds { beginPomodoro() } else { beginTimer(minutes: customMinutes) }
    }

    func leaveStay() {
        stay = nil
        onChange?(activities)
    }

    func answer(to front: Stay.App) -> Stay.Answer { stay?.answer(to: front, at: .now) ?? .nothing }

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
