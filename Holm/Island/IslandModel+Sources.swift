import AppKit
import IslandCore
import SwiftUI

/// Where the activities come from, what can be done with them, and what the user turns on.
extension IslandModel {
    func connectSources() {
        shortcut.onPress = { [weak self] in self?.toggle() }
        levelKeys.onPress = { [weak self] in self?.press($0, isFine: $1) ?? false }
        timer.onChange = { [weak self] in
            self?.publish($0, from: "timer")
            self?.keepFront(isAttempt: false)
        }
        connectStay()
        timer.onStart = { [weak self] in
            guard let self else { return }
            shine(Glow(color: timer.color, strength: 0.3))
        }
        stopwatch.onChange = { [weak self] in self?.publish($0, from: "stopwatch") }
        calendar.onChange = { [weak self] in self?.publish($0, from: "calendar") }
        reminders.onChange = { [weak self] in self?.publish($0, from: "reminders") }
        microphone.onChange = { [weak self] in self?.publishCapture() }
        dictation.onText = { [weak self] in self?.quickEntry.write($0) }
        camera.onChange = { [weak self] in
            guard let self else { return }
            publishCapture()
            // Seen even by somebody who looks elsewhere.
            if !camera.cameras.isEmpty, preferences.shows(.microphone) { shine(Glow(color: .islandCamera, strength: 0.35)) }
        }
        awake.onChange = { [weak self] in self?.publish($0, from: "awake") }
        agents.onChange = { [weak self] in self?.publish($0, from: "agents") }
        system.onNoticeUpdate = { [weak self] in self?.update($0) }
        system.onChange = { [weak self] in self?.publish($0, from: "system") }
        system.onNotice = { [weak self] in self?.notify($0, for: $0.kind == .batteryLow ? HoverMachine.screenshotDuration : HoverMachine.noticeDuration + 0.6) }
        system.onPowerChange = { [weak self] in self?.brightness.powerDidChange() }
        audio.onNotice = { [weak self] in self?.notify($0) }
        audio.onNoticeUpdate = { [weak self] in self?.update($0) }
        audio.onVolumeChange = { [weak self] in self?.levelDidChange(.volume) }
        brightness.onChange = { [weak self] in self?.levelDidChange(.brightness) }
        music.onChange = { [weak self] in self?.publish($0, from: "music") }
        music.onProgress = { [weak self] in self?.sleepTimer.follow() }
        music.onNewCover = { [weak self] color in
            // Barely there, and never on top of a light that means something.
            guard let self, preferences.shows(.music), showsCover, glow == nil else { return }
            shine(Glow(color: Color(nsColor: color), strength: 0.12))
        }
        downloads.onChange = { [weak self] in self?.publish($0, from: "downloads") }
        downloads.onFinish = { [weak self] in self?.downloadDidFinish($0) }
        connection.onNotice = { [weak self] in self?.notify($0, for: HoverMachine.announcementDuration) }
        disks.onNotice = { [weak self] in self?.notify($0, for: $0.action == nil ? HoverMachine.noticeDuration : HoverMachine.screenshotDuration) }
        locks.onChange = { [weak self] in $0 ? self?.screenDidLock() : self?.screenDidUnlock() }
        screenshots.onNew = { [weak self] url in Task { await self?.collect(url) } }
    }

    func startSources() {
        shortcut.start()
        publish(timer.activities, from: "timer")
        publish(stopwatch.activities, from: "stopwatch")
        apps.start()
        calendar.start()
        reminders.start()
        agents.start()
        system.start()
        audio.start()
        microphone.start()
        camera.start()
        brightness.start()
        music.start()
        connection.start()
        Task { await shelf.restore(readsScreenshots: preferences.collectsScreenshots) }
        disks.start()
        locks.start()
        if preferences.keepsClipboard { clipboard.resume() }
        if preferences.collectsScreenshots { screenshots.start() }
        SoundLevels.shared.turn(preferences.followsSound)
        if preferences.showsDownloads { downloads.start() }
        feed.followClock()
    }

    func publish(_ list: [Activity], from source: String) { feed.publish(list, from: source) }

    func perform(_ action: Activity.Action) {
        switch action {
        case .join(let url): NSWorkspace.shared.open(url)
        case .completeReminder(let id): Task { await reminders.complete(id) }
        case .stopTimer: timer.stop()
        case .pauseTimer: timer.pause()
        case .resumeTimer: timer.resume()
        case .startBreak, .startFocus: timer.startOfferedPhase()
        case .togglePlayback: music.send(.toggle)
        case .letSleep: awake.stop()
        case .muteMicrophone: microphone.mute()
        case .unmuteMicrophone: microphone.unmute()
        case .addToShelf(let url):
            shelf.add([.file(url)])
            open(.shelf)
        case .eject(let url): disks.eject(url)
        }
        // What was announced stays as it was, button and all, for as long as the pointer rests on it.
        if action.isAnswer, !isOpen { close() }
    }

    // MARK: What the user turns on

    func keepClipboard(_ isOn: Bool) {
        preferences.keepsClipboard = isOn
        isOn ? clipboard.turnOn() : clipboard.turnOff()
    }

    func showLyrics(_ isOn: Bool) {
        preferences.showsLyrics = isOn
        if !isOn { lyrics.forget() }
    }

    /// Camera and microphone are mostly one call, so they are one thing.
    private func publishCapture() {
        publish(MicrophoneUse.activities(for: microphone.programs, isMuted: microphone.isMuted, cameras: camera.cameras), from: "microphone")
    }

    func translate(_ text: String) {
        translation.translate(text)
        open(.translation)
    }

    /// The words in a picture on the shelf.
    func translate(textIn file: URL) {
        Task {
            guard let text = await TextReader.text(in: file) else { return shelf.copyText(in: file) }
            translate(text)
        }
    }

    func followSound(_ isOn: Bool) {
        preferences.followsSound = isOn
        SoundLevels.shared.turn(isOn)
    }

    func collectScreenshots(_ isOn: Bool) {
        preferences.collectsScreenshots = isOn
        isOn ? screenshots.start() : screenshots.stop()
    }

    func showDownloads(_ isOn: Bool) {
        preferences.showsDownloads = isOn
        isOn ? downloads.start() : downloads.stop()
    }

    func downloadDidFinish(_ url: URL) {
        notify(
            Activity(id: "download-\(url.lastPathComponent)", kind: .downloadFinished, title: url.lastPathComponent, detail: "Downloaded", action: .addToShelf(url)),
            for: HoverMachine.screenshotDuration
        )
    }

    private func collect(_ url: URL) async {
        guard await shelf.addScreenshot(url) else { return }
        notify(
            Activity(id: "screenshot-\(url.lastPathComponent)", kind: .screenshotTaken, title: "Screenshot", detail: "Drag it from here"),
            for: HoverMachine.screenshotDuration
        )
    }
}
