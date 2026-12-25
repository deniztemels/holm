import Foundation
import IslandCore

/// Stops the music after a while, for falling asleep. The volume goes down first and is back as soon as it is quiet.
@Observable
final class SleepTimerStore {
    private(set) var choice: SleepChoice? {
        didSet { stayPunctual() }
    }
    /// Unknown for the end of a song that rests.
    private(set) var end: Date?
    @ObservationIgnored private var songEnd: SongEnd?
    @ObservationIgnored private let music: MusicStore
    @ObservationIgnored private let audio: AudioStore
    @ObservationIgnored private var ending: Task<Void, Never>?
    @ObservationIgnored private var activity: (any NSObjectProtocol)?
    private let wait = Schedule()
    private let looks = Schedule()

    init(music: MusicStore, audio: AudioStore) {
        self.music = music
        self.audio = audio
    }

    var canWaitForSong: Bool { music.state?.isPlaying == true && music.progress != nil }

    func start(_ choice: SleepChoice) {
        stop()
        self.choice = choice
        switch choice {
        case .minutes(let minutes): start(for: Double(minutes) * 60)
        case .endOfSong:
            songEnd = SongEnd(song: song)
            follow()
            // Spotify does not tell when somebody moves its position.
            looks.every(10, tolerance: 3) { [weak self] in await self?.music.refreshPosition() }
        }
    }

    private func start(for seconds: Double) {
        end = .now + seconds
        wait.once(after: max(seconds - SleepFade.duration, 0)) { [weak self] in self?.finish(fades: true) }
    }

    /// Also in the middle of getting quieter, and then the volume is back at once.
    func stop() {
        wait.cancel()
        looks.cancel()
        ending?.cancel()
        ending = nil
        audio.endFade()
        choice = nil
        end = nil
        songEnd = nil
    }

    /// The screen is dark by then, and macOS would let an app that nobody sees come late. The Mac itself may still sleep.
    private func stayPunctual() {
        if choice == nil {
            activity.map(ProcessInfo.processInfo.endActivity)
            activity = nil
        } else if activity == nil {
            activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Stops the music later")
        }
    }

    // MARK: The end of a song

    private var song: String { music.state.map { "\($0.app)\n\($0.title)\n\($0.artist)" } ?? "" }

    /// The music has changed, or somebody moved it.
    func follow() {
        // Without a player there is nothing to wait for.
        guard ending == nil, music.state != nil, let songEnd else { return }
        switch songEnd.step(song, music.progress, at: .now) {
        case .idle:
            end = nil
            wait.cancel()
        case .wait(let date):
            end = date
            wait.once(after: max(date.timeIntervalSinceNow, 0)) { [weak self] in
                // It may have been moved back since the last look.
                Task {
                    await self?.music.refreshPosition()
                    self?.follow()
                }
            }
        case .pause: finish(fades: false)
        }
    }

    // MARK: Stopping the music

    private func finish(fades: Bool) {
        guard music.state?.isPlaying == true else { return stop() }
        ending = Task {
            if fades { guard await fade() else { return stop() } }
            guard !Task.isCancelled else { return }
            await music.pause()
            // Loud again only after it is quiet. If the player does not listen, it stays quiet, because somebody sleeps.
            for _ in 0..<40 where music.state?.isPlaying == true { try? await Task.sleep(for: .seconds(0.1)) }
            // The last sound is still on its way to wireless headphones.
            if music.state?.isPlaying != true { try? await Task.sleep(for: .seconds(0.6)) }
            guard !Task.isCancelled else { return }
            audio.endFade(restores: music.state?.isPlaying != true)
            stop()
        }
    }

    /// Returns false if somebody moved the volume, because then nobody sleeps.
    private func fade() async -> Bool {
        guard audio.beginFade() else { return true }
        for step in 1...SleepFade.steps {
            try? await Task.sleep(for: .seconds(SleepFade.duration / Double(SleepFade.steps)))
            // It may also end by itself.
            guard !Task.isCancelled, music.state?.isPlaying == true else { return true }
            guard audio.fade(to: SleepFade.level(at: Double(step) / Double(SleepFade.steps))) else { return false }
        }
        return true
    }

    #if DEBUG
    /// The end is this far away.
    func rehearse(seconds: Double) {
        stop()
        choice = .minutes(15)
        start(for: seconds)
    }
    #endif
}
