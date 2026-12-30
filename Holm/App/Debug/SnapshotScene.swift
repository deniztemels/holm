#if DEBUG
import Foundation
import IslandCore

/// One state of the island worth a picture.
struct SnapshotScene {
    enum State { case closed, peek, announcement, receiving, open(IslandScreen) }

    enum Key: UInt16 {
        case letterN = 45, letterO = 31, tab = 48, down = 125, up = 126, right = 124, left = 123, escape = 53, enter = 36, space = 49

        var characters: String {
            switch self {
            case .letterN: "n"
            case .letterO: "o"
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
    /// Changes the stores themselves, so these scenes only run on the model made for pictures.
    var setUp: (@MainActor (IslandModel) -> Void)?
    var activities: [Activity] = []
    var state = State.closed
    /// Typed into the panel once it is open.
    var keys: [Key] = []
    /// Until the picture is taken. A level is gone again after a moment.
    var rest = 1.3
    /// Dropped through the same view that a real drag reaches.
    var droppedFiles: [URL] = []

    func prepare(_ model: IslandModel) {
        model.close()
        model.publish([], from: "mock")
        model.publish(activities, from: "mock")
        setUp?(model)
        switch state {
        case .closed, .peek: model.close()
        case .announcement: break
        case .receiving: model.beginDrop()
        case .open(let screen): model.open(screen)
        }
    }

    private static func sing(_ model: IslandModel, at position: Double) {
        var song = MockData.song
        song.position = position
        model.preferences.showsLyrics = true
        model.lyrics.show(MockData.lyrics, for: song)
        // The same song twice is no news, and its position would stay.
        model.music.show(nil)
        model.music.show(song, image: MockData.covers[0])
    }

    /// Another song after one with words. This one has none, or nobody knows yet.
    private static func follow(_ model: IslandModel, knowsNext: Bool) {
        sing(model, at: 13)
        Task {
            try? await Task.sleep(for: .seconds(0.6))
            var song = MockData.nextSong
            if knowsNext { model.lyrics.show(nil, for: song) } else { song.title = "Nobody Knows Yet" }
            model.music.show(song, image: MockData.covers[1])
        }
    }

    private static func write(_ name: String, _ text: String, _ state: QuickEntryStore.State = .typing) -> SnapshotScene {
        SnapshotScene(name: name, setUp: { model in
            model.open(.quickEntry)
            model.quickEntry.restore(text, state)
        }, state: .open(.quickEntry))
    }

    static let all: [SnapshotScene] = [
        SnapshotScene(name: "everything", setUp: { model in
            model.timer.stop()
            model.shelf.removeAll()
            model.calendar.show([], access: .denied)
            MockData.play(on: model)
        }, activities: [MockData.event, MockData.timer], state: .open(.home)),
        SnapshotScene(name: "welcome", state: .open(.welcome)),
        SnapshotScene(name: "welcome-gestures", state: .open(.welcome), keys: [.tab, .space]),
        SnapshotScene(name: "charger", setUp: { model in
            model.notify(Activity(id: "power", kind: .powerConnected, title: "Plugged in", detail: "Charging", badge: "68%", progress: 0.68))
        }, state: .announcement, rest: 1.6),
        SnapshotScene(name: "charged", setUp: { model in
            model.notify(Activity(id: "power", kind: .powerConnected, title: "Fully charged", badge: "100%", progress: 1))
        }, state: .announcement, rest: 1.6),
        SnapshotScene(name: "battery-low", setUp: { model in
            model.notify(Activity(id: "power", kind: .batteryLow, title: "Low Battery", detail: "40m left", badge: "20%", progress: 0.2))
        }, state: .announcement, rest: 1.2),
        SnapshotScene(name: "headphones", setUp: { model in
            model.notify(Activity(id: "output", kind: .outputConnected, title: "AirPods Pro", badge: "52%", symbol: "airpods.pro", progress: 0.52))
        }, state: .announcement),
        SnapshotScene(name: "headphones-low", setUp: { model in
            model.notify(Activity(id: "output", kind: .outputConnected, title: "Headphones With a Very Long Name", badge: "9%", symbol: "headphones", progress: 0.09))
        }, state: .announcement),
        SnapshotScene(name: "headphones-silent", setUp: { model in
            model.notify(Activity(id: "output", kind: .outputConnected, title: "Living Room", symbol: "hifispeaker"))
        }, state: .announcement),
        SnapshotScene(name: "volume", setUp: { model in
            model.audio.show(MockData.outputs, volume: 0.5)
            model.perform(ClosedGesture.Event.level(20))
        }, state: .announcement, rest: 0.8),
        SnapshotScene(name: "volume-muted", setUp: { model in
            model.audio.show(MockData.outputs, volume: 0.05)
            model.perform(ClosedGesture.Event.level(-20))
        }, state: .announcement, rest: 0.8),
        SnapshotScene(name: "brightness", setUp: { $0.brightness.show(0.81) }, state: .announcement, rest: 0.8),
        SnapshotScene(name: "brightness-low", setUp: { $0.brightness.show(0.19) }, state: .announcement, rest: 0.8),
        SnapshotScene(name: "long-title", setUp: { model in
            model.music.show(PlayerState(
                player: .music, title: "A Very Long Title That Does Not Fit Beside the Cover", artist: "Neon Harbor",
                isPlaying: true, duration: 251, position: 26
            ), image: MockData.covers[1])
        }, state: .open(.home)),
        SnapshotScene(name: "welcome-no-shortcut", setUp: { $0.shortcut.show(.usedByMacOS) }, state: .open(.welcome)),
        SnapshotScene(name: "hover-open", setUp: { $0.preferences.hoverAction = .open }, activities: [MockData.timer], state: .peek),
        SnapshotScene(name: "hidden-timer", setUp: { model in
            model.preferences.hoverAction = .peek
            model.preferences.setShows(false, .timer)
        }, activities: [MockData.timer], state: .open(.home)),
        SnapshotScene(name: "shown-timer", setUp: { $0.preferences.setShows(true, .timer) }, activities: [MockData.timer], state: .open(.home)),
        SnapshotScene(name: "quiet"),
        SnapshotScene(name: "quiet-peek", state: .peek),
        SnapshotScene(name: "timer", activities: [MockData.timer, MockData.music]),
        SnapshotScene(name: "two", setUp: { model in
            MockData.play(on: model)
            model.timer.show(MockData.countdown(25, left: 1072))
        }),
        SnapshotScene(name: "three", setUp: { model in
            MockData.play(on: model)
            model.timer.show(MockData.countdown(25, left: 1072))
            model.stopwatch.show(MockData.watch())
        }),
        SnapshotScene(name: "two-hover", setUp: { model in
            MockData.play(on: model)
            model.timer.show(MockData.countdown(25, left: 1072))
            model.preferences.home = HomeList([.music])
        }, state: .peek),
        SnapshotScene(name: "event-timer", setUp: { model in
            model.preferences.home = .standard
            model.music.show(nil)
            model.timer.show(MockData.countdown(25, left: 1072))
        }, activities: [MockData.event]),
        SnapshotScene(name: "two-calls", setUp: { $0.timer.show(MockData.countdown(25, left: 1072)) }, activities: [MockData.agent]),
        SnapshotScene(name: "event", activities: [MockData.event]),
        SnapshotScene(name: "music", setUp: MockData.play),
        SnapshotScene(name: "timer-peek", activities: [MockData.timer], state: .peek),
        SnapshotScene(name: "event-peek", activities: [MockData.event, MockData.music], state: .peek),
        SnapshotScene(name: "agent-announcement", activities: [MockData.agent], state: .announcement),
        SnapshotScene(name: "home", activities: [MockData.event, MockData.timer], state: .open(.home)),
        SnapshotScene(name: "home-empty", state: .open(.home)),
        SnapshotScene(name: "shelf-empty", setUp: { $0.shelf.removeAll() }, state: .open(.shelf)),
        SnapshotScene(name: "drop", state: .receiving),
        SnapshotScene(name: "drop-done", state: .receiving, droppedFiles: MockData.files),
        SnapshotScene(name: "shelf", state: .open(.shelf)),
        SnapshotScene(name: "drop-link", setUp: { $0.shelf.removeAll() }, state: .receiving, droppedFiles: [URL(string: "https://www.example.com/reading/later")!]),
        SnapshotScene(name: "shelf-mixed", setUp: { model in
            model.shelf.removeAll()
            model.shelf.add([
                .file(MockData.files[0]), .link(URL(string: "https://www.example.com/reading/later")!, title: "An article worth reading twice, or at least once"),
                .text("The one sentence that explains the whole chapter and then some more"), .link(URL(string: "https://www.example.com/reading/later/again")!, title: nil)
            ])
        }, state: .open(.shelf)),
        // Uses whatever the hook script left in `<folder>/agents`.
        SnapshotScene(name: "agent-running", activities: [MockData.working]),
        SnapshotScene(name: "agent-running-peek", activities: [MockData.working], state: .peek),
        SnapshotScene(name: "agent-done", activities: [MockData.done], state: .announcement),
        SnapshotScene(name: "agent-files", state: .open(.home)),
        SnapshotScene(name: "music-peek", setUp: MockData.play, state: .peek),
        SnapshotScene(name: "music-home", setUp: MockData.play, state: .open(.home)),
        SnapshotScene(name: "modes-spotify", setUp: { model in
            sing(model, at: 13)
            model.music.show(MockData.song, image: MockData.covers[0], modes: PlayerModes(isShuffling: true, repeats: .off))
        }, state: .open(.home)),
        SnapshotScene(name: "modes-music", setUp: { model in
            var song = MockData.song
            song.app = MusicPlayer.music.rawValue
            model.preferences.showsLyrics = false
            model.music.show(song, image: MockData.covers[0], modes: PlayerModes(isShuffling: false, repeats: .one, isFavorite: true))
        }, state: .open(.home)),
        SnapshotScene(name: "music-endless", setUp: { model in
            var song = MockData.song
            song.duration = nil
            model.preferences.showsLyrics = false
            model.music.show(song, image: MockData.covers[0])
        }, state: .open(.home)),
        // One without words after one with them: the line leaves, the buttons stay.
        SnapshotScene(name: "lyrics-gone", setUp: { follow($0, knowsNext: true) }, state: .open(.home), rest: 2),
        // The dark ground has given up waiting for words.
        SnapshotScene(name: "lyrics-gone-later", setUp: { follow($0, knowsNext: true) }, state: .open(.home), rest: 12.5),
        SnapshotScene(name: "lyrics-awaited", setUp: { follow($0, knowsNext: false) }, state: .open(.home), rest: 2),
        // Set up shortly before the notice, so the picture also proves that it comes by itself.
        SnapshotScene(name: "next-song", setUp: { model in
            var song = MockData.song
            song.app = MusicPlayer.music.rawValue
            song.position = 240.2
            model.preferences.showsLyrics = false
            model.music.show(nil)
            model.music.show(song, image: MockData.covers[0], modes: PlayerModes(isShuffling: false, repeats: .off, isFavorite: false), nextSong: "Paper Lanterns")
        }, state: .open(.home), rest: 2),
        SnapshotScene(name: "next-song-early", setUp: { model in
            var song = MockData.song
            song.app = MusicPlayer.music.rawValue
            song.position = 230
            model.preferences.showsLyrics = false
            model.music.show(nil)
            model.music.show(song, image: MockData.covers[0], modes: PlayerModes(isShuffling: false, repeats: .off, isFavorite: false), nextSong: "Paper Lanterns")
        }, state: .open(.home)),
        // Starts a second before the next line, which has to come by itself.
        SnapshotScene(name: "lyrics-turn", setUp: { sing($0, at: 11) }, state: .open(.home), rest: 2.5),
        SnapshotScene(name: "lyrics-last-turn", setUp: { sing($0, at: 66) }, state: .open(.lyrics), rest: 2.5),
        SnapshotScene(name: "lyrics-page-turn", setUp: { sing($0, at: 11) }, state: .open(.lyrics), rest: 2.5),
        SnapshotScene(name: "lyrics-home", setUp: { sing($0, at: 13) }, state: .open(.home)),
        SnapshotScene(name: "lyrics", setUp: { sing($0, at: 18) }, state: .open(.lyrics)),
        SnapshotScene(name: "lyrics-start", setUp: { sing($0, at: 0) }, state: .open(.lyrics)),
        SnapshotScene(name: "lyrics-long", setUp: { sing($0, at: 23) }, state: .open(.lyrics)),
        SnapshotScene(name: "lyrics-interlude", setUp: { sing($0, at: 44) }, state: .open(.lyrics)),
        SnapshotScene(name: "lyrics-end", setUp: { sing($0, at: 80) }, state: .open(.lyrics)),
        SnapshotScene(name: "music-agent", setUp: MockData.play, activities: [MockData.agent, MockData.timer], state: .open(.home)),
        SnapshotScene(name: "calendar", setUp: { $0.calendar.show(MockData.week, access: .allowed) }, state: .open(.calendar)),
        SnapshotScene(
            name: "calendar-friday", setUp: { $0.calendar.show(MockData.week, access: .allowed) },
            state: .open(.calendar), keys: [.tab, .tab, .tab, .tab, .space]
        ),
        SnapshotScene(
            name: "timer-agent", setUp: { $0.timer.show(MockData.countdown(25, left: 1072)) },
            activities: [MockData.working], state: .open(.home)
        ),
        SnapshotScene(name: "reminders", setUp: { model in
            model.calendar.show([], access: .allowed)
            model.reminders.show(MockData.reminders, done: ["day"], access: .allowed)
        }, state: .open(.calendar)),
        SnapshotScene(name: "reminders-events", setUp: { model in
            model.calendar.show(Array(MockData.week.prefix(1)), access: .allowed)
            model.reminders.show(MockData.reminders, access: .allowed)
        }, state: .open(.calendar)),
        SnapshotScene(name: "reminders-ask", setUp: { model in
            model.calendar.show(Array(MockData.week.prefix(1)), access: .allowed)
            model.reminders.show([], access: .notAsked)
        }, state: .open(.calendar)),
        SnapshotScene(name: "reminder-due", activities: Reminder.activities(for: [Reminder(id: "due", title: "Call the dentist", due: .now, hasTime: true)])),
        SnapshotScene(name: "reminder-due-peek", activities: Reminder.activities(for: [Reminder(id: "due", title: "Call the dentist", due: .now, hasTime: true)]), state: .peek),
        SnapshotScene(name: "countdown", setUp: { model in
            model.calendar.show(MockData.week, access: .allowed)
            model.calendar.show([MockData.exam("MATH 201 final", in: 12, .systemBlue)])
        }, state: .open(.calendar)),
        SnapshotScene(name: "countdown-three", setUp: { model in
            model.calendar.show(Array(MockData.week.prefix(1)), access: .allowed)
            model.reminders.show(MockData.reminders, access: .allowed)
            model.calendar.show([
                MockData.exam("CS 300 midterm", in: 1, .systemOrange), MockData.exam("MATH 201 final", in: 12, .systemBlue),
                MockData.exam("Introduction to Algorithms final exam in the big hall of the faculty", in: 124, .systemPurple)
            ])
        }, state: .open(.calendar)),
        SnapshotScene(name: "countdown-month", setUp: { model in
            model.calendar.show(MockData.week, access: .allowed)
            model.reminders.show(MockData.reminders, access: .allowed)
            model.calendar.show([1, 12, 124].map { MockData.exam("Exam \($0)", in: $0, .systemBlue) })
        }, state: .open(.calendar)),
        SnapshotScene(name: "countdown-empty", setUp: { model in
            model.calendar.show([], access: .allowed)
            model.calendar.show([MockData.exam("MATH 201 final", in: 0, .systemBlue)])
        }, state: .open(.calendar)),
        SnapshotScene(name: "calendar-empty", setUp: { $0.calendar.show([], access: .allowed) }, state: .open(.calendar)),
        SnapshotScene(name: "calendar-week", setUp: { $0.calendar.show(MockData.week, access: .allowed); $0.calendar.prefersMonth(false) }, state: .open(.calendar)),
        SnapshotScene(name: "event-detail", setUp: { model in
            model.calendar.show(MockData.week, access: .allowed)
            model.calendar.look(at: MockData.week[0])
        }, state: .open(.calendar)),
        SnapshotScene(name: "calendar-other-day", setUp: { $0.calendar.show(MockData.week, access: .allowed) }, state: .open(.calendar), keys: Array(repeating: .tab, count: 32) + [.space]),
        SnapshotScene(name: "translation", setUp: { $0.translation.show("Meet at the ferry at seven", .done("Yedide iskelede buluşalım")) }, state: .open(.translation)),
        SnapshotScene(name: "translation-missing", setUp: { $0.translation.show("Meet at the ferry at seven", .missing) }, state: .open(.translation)),
        SnapshotScene(name: "translation-long", setUp: { model in
            model.translation.show(String(repeating: "The ferry leaves at seven and nobody waits. ", count: 12), .done(String(repeating: "Vapur yedide kalkıyor ve kimse beklemiyor. ", count: 14)))
        }, state: .open(.translation)),
        SnapshotScene(name: "translation-real", setUp: { $0.translation.translate("Meet at the ferry at seven") }, state: .open(.translation)),
        SnapshotScene(name: "entry-empty", setUp: { $0.dictation.show(.off) }, state: .open(.quickEntry)),
        SnapshotScene(name: "entry-listening", setUp: { $0.dictation.show(.listening, level: 0.7) }, state: .open(.quickEntry)),
        SnapshotScene(name: "entry-blocked", setUp: { $0.dictation.show(.blocked) }, state: .open(.quickEntry)),
        write("entry", "yarın 14:00 dişçi"),
        write("entry-timer", "25 min"),
        write("entry-long", "cuma 10'da Introduction to Algorithms final sınavı için sınıfa git"),
        write("entry-untitled", "tomorrow at 5pm"),
        write("entry-done", "kitabı pazartesi iade et", .done),
        write("entry-failed", "süt al", .failed),
        SnapshotScene(name: "entry-typed", state: .open(.home), keys: [.letterN, .letterO, .space, .letterN]),
        SnapshotScene(name: "entry-saved", setUp: { $0.reminders.show([], access: .allowed) }, state: .open(.calendar), keys: [.tab, .letterN, .letterO, .enter], rest: 0.7),
        SnapshotScene(name: "disk", setUp: { $0.notify(MockData.disk.connected, for: 5) }, state: .announcement),
        SnapshotScene(name: "disk-out", setUp: { $0.notify(MockData.disk.ejected(true), for: 5) }, state: .announcement),
        SnapshotScene(name: "offline", setUp: { $0.notify(Activity(id: "connection", kind: .connectionLost, title: "No internet"), for: 5) }, state: .announcement),
        SnapshotScene(name: "lock", setUp: { $0.screenDidLock() }),
        SnapshotScene(name: "unlock-music", setUp: { MockData.play(on: $0); $0.screenDidLock(); $0.screenDidUnlock() }, rest: 0.9),
        SnapshotScene(name: "calendar-ask", state: .open(.calendar)),
        SnapshotScene(name: "calendar-denied", setUp: { $0.calendar.show([], access: .denied) }, state: .open(.calendar)),
        SnapshotScene(name: "controls", setUp: MockData.fillControls, state: .open(.controls)),
        SnapshotScene(name: "controls-low", setUp: { model in
            MockData.fillControls(on: model)
            model.audio.show([AudioOutput(id: 9, name: "Headphones With a Very Long Name", symbol: "headphones")] + MockData.outputs, volume: 0.3, battery: 0.09)
        }, state: .open(.controls)),
        SnapshotScene(name: "music-blocked", setUp: { $0.music.show(MockData.song, isBlocked: true) }, activities: [MockData.timer], state: .open(.home)),
        SnapshotScene(name: "music-gone", setUp: { $0.music.show(nil) }, state: .open(.home)),
        SnapshotScene(name: "live-music", state: .open(.home)),
        SnapshotScene(name: "controls-time", setUp: { model in
            MockData.fillControls(on: model)
            model.system.show(MockData.reading, battery: BatteryState(level: 0.52, isPluggedIn: false, minutesLeft: 200))
        }, state: .open(.controls)),
        SnapshotScene(name: "controls-charging", setUp: { model in
            MockData.fillControls(on: model)
            model.system.show(MockData.reading, battery: BatteryState(level: 0.68, isPluggedIn: true, minutesLeft: 47))
        }, state: .open(.controls)),
        SnapshotScene(name: "download", activities: [MockData.download]),
        SnapshotScene(name: "download-peek", activities: [MockData.download], state: .peek),
        SnapshotScene(name: "download-music", setUp: { $0.music.show(MockData.song, image: MockData.covers[0]) }, activities: [MockData.download, MockData.music]),
        SnapshotScene(name: "download-done", setUp: { $0.downloadDidFinish(URL(filePath: "/System/Applications/Chess.app")) }, state: .announcement),
        // Only for the README.
        SnapshotScene(name: "poster-hero", setUp: { model in
            MockData.playPoster(on: model)
            model.timer.show(MockData.countdown(25, left: 1072))
        }, state: .open(.home)),
        SnapshotScene(name: "poster-two", setUp: { model in
            MockData.playPoster(on: model)
            model.timer.show(MockData.countdown(25, left: 1072))
        }),
        SnapshotScene(name: "poster-music", setUp: MockData.playPoster),
        SnapshotScene(name: "poster-lyrics", setUp: MockData.playPoster, state: .open(.lyrics)),
        SnapshotScene(name: "poster-clipboard", setUp: { $0.clipboard.show(MockData.posterClipboard) }, state: .open(.clipboard)),
        SnapshotScene(name: "poster-calendar", setUp: { model in
            let orange = CalendarEvent.RGB(red: 1, green: 0.62, blue: 0.2), blue = CalendarEvent.RGB(red: 0.35, green: 0.7, blue: 1)
            model.calendar.show([CalendarEvent(
                id: "poster", title: "Design review", location: "Studio", start: .now - 600, end: .now + 2400, meetingLink: URL(string: "https://zoom.us/j/1"), color: orange
            )] + [-9, -5, -4, 3, 5].enumerated().map { index, day in
                // A dot here and there in the month.
                let start = Date.now + Double(day) * 86_400
                return CalendarEvent(id: "other \(index)", title: "Studio day", start: start, end: start + 3600, color: index.isMultiple(of: 2) ? blue : orange)
            }, access: .allowed)
            let today = Calendar.current.startOfDay(for: .now)
            model.reminders.show([
                Reminder(id: "plants", title: "Water the plants", due: today, hasTime: false, color: blue),
                Reminder(id: "book", title: "Return the book", due: today, hasTime: false, color: orange)
            ], access: .allowed)
        }, state: .open(.calendar)),
        SnapshotScene(name: "poster-controls", setUp: { model in
            MockData.fillControls(on: model)
            model.system.show(SystemReading(processor: 0.26, memory: 0.58, disk: 0.6), battery: BatteryState(level: 0.68, isPluggedIn: true, minutesLeft: 47))
        }, state: .open(.controls)),
        SnapshotScene(name: "poster-shelf", setUp: { model in
            model.shelf.removeAll()
            model.shelf.add([
                .file(URL(filePath: "/System/Applications/Notes.app")), .link(URL(string: "https://www.apple.com/macos")!, title: "What is new in macOS"),
                .text("Meet at the ferry at seven")
            ])
        }, state: .open(.shelf)),
        SnapshotScene(name: "live-controls", state: .open(.controls)),
        SnapshotScene(name: "sound-fixed", setUp: { $0.audio.show(MockData.outputs.reversed(), volume: nil) }, state: .open(.controls)),
        SnapshotScene(name: "key-slider", setUp: { $0.audio.show(MockData.outputs, volume: 0.5) }, state: .open(.controls), keys: [.tab, .down, .right, .right]),
        SnapshotScene(name: "edit", setUp: { $0.preferences.home = HomeList([.music, .timer, .system]) }, state: .open(.edit)),
        SnapshotScene(name: "now-full", setUp: { model in
            MockData.play(on: model)
            MockData.fillControls(on: model)
            model.timer.show(MockData.countdown(25, left: 610), MockData.pomodoro(step: 2))
            model.preferences.home = HomeList([.music, .timer, .system])
        }, state: .open(.home)),
        SnapshotScene(name: "now-other", setUp: { model in
            MockData.play(on: model)
            MockData.fillControls(on: model)
            model.timer.stop()
            model.shelf.add(MockData.files.map(ShelfItem.file))
            model.calendar.show(MockData.week, access: .allowed)
            model.preferences.home = HomeList([.event, .music, .sound, .shelf, .timer])
        }, state: .open(.home)),
        SnapshotScene(name: "now-all", setUp: { model in
            MockData.play(on: model)
            MockData.fillControls(on: model)
            model.timer.show(MockData.countdown(25, left: 610), MockData.pomodoro(step: 2))
            model.preferences.home = HomeList(HomeList.Module.allCases)
        }, state: .open(.home)),
        SnapshotScene(name: "now-standard", setUp: { model in
            MockData.play(on: model)
            model.shelf.removeAll()
            model.preferences.home = .standard
        }, state: .open(.home)),
        SnapshotScene(
            name: "battery-peek", activities: BatteryState(level: 0.08, isPluggedIn: false).activities, state: .peek
        ),
        SnapshotScene(name: "camera", activities: MicrophoneUse.activities(for: [], isMuted: false, cameras: ["FaceTime HD Camera"])),
        SnapshotScene(name: "camera-peek", activities: MicrophoneUse.activities(for: [], isMuted: false, cameras: ["FaceTime HD Camera"]), state: .peek),
        SnapshotScene(name: "camera-call", activities: MicrophoneUse.activities(for: ["Zoom"], isMuted: false, cameras: ["FaceTime HD Camera"]), state: .peek),
        SnapshotScene(name: "camera-muted", activities: MicrophoneUse.activities(for: ["Zoom"], isMuted: true, cameras: ["FaceTime HD Camera"]), state: .peek),
        SnapshotScene(name: "camera-timer", activities: [MockData.timer] + MicrophoneUse.activities(for: ["Zoom"], isMuted: false, cameras: ["FaceTime HD Camera"])),
        SnapshotScene(name: "microphone", activities: MicrophoneUse.activities(for: ["Zoom"], isMuted: false)),
        SnapshotScene(name: "microphone-peek", activities: MicrophoneUse.activities(for: ["Zoom"], isMuted: false), state: .peek),
        SnapshotScene(name: "microphone-muted", activities: MicrophoneUse.activities(for: ["Google Chrome"], isMuted: true), state: .peek),
        SnapshotScene(name: "microphone-timer", activities: [MockData.timer] + MicrophoneUse.activities(for: ["Zoom"], isMuted: false)),
        SnapshotScene(name: "microphone-music", setUp: MockData.play, activities: MicrophoneUse.activities(for: ["Zoom"], isMuted: false)),
        SnapshotScene(name: "clipboard", setUp: { $0.clipboard.show(MockData.clipboard) }, state: .open(.clipboard)),
        SnapshotScene(name: "clipboard-search", setUp: { $0.clipboard.show(MockData.clipboard) }, state: .open(.clipboard), keys: [.letterN, .letterO]),
        SnapshotScene(name: "clipboard-escape", setUp: { $0.clipboard.show(MockData.clipboard) }, state: .open(.clipboard), keys: [.letterN, .escape]),
        SnapshotScene(name: "clipboard-nothing", setUp: { $0.clipboard.show(MockData.clipboard, query: "xyz") }, state: .open(.clipboard)),
        SnapshotScene(name: "awake", activities: [AwakeSpan.twoHours.activity(from: .now)]),
        SnapshotScene(name: "awake-peek", activities: [AwakeSpan.twoHours.activity(from: .now)], state: .peek),
        SnapshotScene(name: "awake-timer", activities: [MockData.timer, AwakeSpan.twoHours.activity(from: .now)]),
        SnapshotScene(name: "awake-open", activities: [AwakeSpan.untilTurnedOff.activity(from: .now)], state: .open(.home)),
        SnapshotScene(name: "battery", activities: BatteryState(level: 0.08, isPluggedIn: false).activities),
        SnapshotScene(name: "battery-critical", activities: BatteryState(level: 0.08, isPluggedIn: false).activities, state: .peek, rest: 1.2),
        SnapshotScene(name: "disk", activities: MockData.reading.activities(processorIsStrained: false), state: .peek),
        SnapshotScene(name: "timer-new", setUp: { $0.timer.stop(); $0.timer.mode = .timer }, state: .open(.timer)),
        SnapshotScene(name: "pomodoro-new", setUp: { $0.timer.stop(); $0.timer.mode = .pomodoro }, state: .open(.timer)),
        SnapshotScene(name: "pomodoro-rounds", setUp: {
            $0.timer.stop()
            $0.timer.mode = .pomodoro
            $0.timer.plan = Pomodoro.Plan(focus: 45, shortBreak: 10, longBreak: 30, rounds: 6)
        }, state: .open(.timer), keys: [.tab, .tab, .tab, .tab, .tab, .tab, .space]),
        SnapshotScene(name: "stopwatch-new", setUp: { $0.timer.stop(); $0.timer.mode = .stopwatch }, state: .open(.timer)),
        SnapshotScene(name: "stopwatch-laps", setUp: { $0.timer.stop(); $0.timer.mode = .stopwatch; $0.stopwatch.show(MockData.watch(laps: 6)) }, state: .open(.timer)),
        // Ten minutes need one more digit while nobody touches anything.
        SnapshotScene(name: "stopwatch-grows", setUp: { $0.timer.stop(); $0.timer.mode = .stopwatch; $0.stopwatch.show(Stopwatch(startingAt: .now - 598)) }, state: .open(.timer), rest: 3.4),
        SnapshotScene(name: "stopwatch-paused", setUp: { $0.timer.stop(); $0.timer.mode = .stopwatch; $0.stopwatch.show(MockData.watch(laps: 2, isPaused: true)) }, state: .open(.timer)),
        SnapshotScene(name: "stopwatch-closed", setUp: { $0.timer.stop(); $0.stopwatch.show(MockData.watch()) }),
        SnapshotScene(name: "stopwatch-closed-paused", setUp: { $0.timer.stop(); $0.stopwatch.show(MockData.watch(isPaused: true)) }),
        SnapshotScene(name: "stopwatch-home", setUp: { $0.timer.stop(); $0.stopwatch.show(MockData.watch(laps: 1)) }, state: .open(.home)),
        SnapshotScene(name: "clocks-closed", setUp: { $0.timer.show(MockData.countdown(25, left: 1072)); $0.stopwatch.show(MockData.watch()) }),
        SnapshotScene(name: "clocks-home", setUp: { $0.timer.show(MockData.countdown(25, left: 1072)); $0.stopwatch.show(MockData.watch(laps: 1)) }, state: .open(.home)),
        SnapshotScene(name: "timer-running", setUp: { $0.timer.show(MockData.countdown(25, left: 1072)) }, state: .open(.timer)),
        SnapshotScene(name: "timer-running-peek", setUp: { $0.timer.show(MockData.countdown(25, left: 1072)) }, state: .peek),
        SnapshotScene(name: "timer-running-closed", setUp: { $0.timer.show(MockData.countdown(25, left: 1072)) }),
        SnapshotScene(name: "timer-long", setUp: { $0.timer.show(MockData.countdown(180, left: 9000)) }, state: .open(.timer)),
        SnapshotScene(name: "timer-long-closed", setUp: { $0.timer.show(MockData.countdown(180, left: 9000)) }),
        SnapshotScene(name: "timer-paused", setUp: { model in
            model.timer.show(MockData.countdown(25, left: 1072))
            model.timer.pause()
        }, state: .open(.timer)),
        SnapshotScene(name: "timer-paused-closed", setUp: { $0.timer.show(MockData.countdown(25, left: 1072)); $0.timer.pause() }),
        SnapshotScene(name: "timer-over", setUp: { $0.timer.show(MockData.countdown(25, left: 0)) }, state: .open(.timer)),
        SnapshotScene(name: "timer-ends-while-open", setUp: { $0.timer.show(MockData.countdown(25, left: 0.6)) }, state: .open(.timer)),
        SnapshotScene(name: "pomodoro-focus", setUp: { $0.timer.show(MockData.countdown(25, left: 610), MockData.pomodoro(step: 2)) }, state: .open(.timer)),
        SnapshotScene(name: "pomodoro-break", setUp: { $0.timer.show(MockData.countdown(5, left: 190), MockData.pomodoro(step: 3)) }, state: .open(.timer)),
        SnapshotScene(name: "pomodoro-break-peek", setUp: { $0.timer.show(MockData.countdown(5, left: 190), MockData.pomodoro(step: 3)) }, state: .peek),
        SnapshotScene(name: "pomodoro-break-closed", setUp: { $0.timer.show(MockData.countdown(5, left: 190), MockData.pomodoro(step: 3)) }),
        SnapshotScene(name: "pomodoro-over", setUp: { $0.timer.show(MockData.countdown(25, left: 0), MockData.pomodoro(step: 2)) }, state: .open(.timer)),
        SnapshotScene(name: "pomodoro-over-peek", setUp: { $0.timer.show(MockData.countdown(25, left: 0), MockData.pomodoro(step: 2)) }, state: .peek),
        SnapshotScene(name: "timer-done", setUp: { $0.timer.stop() }, activities: [MockData.finished], state: .announcement),
        SnapshotScene(name: "key-tab", activities: [MockData.event, MockData.timer], state: .open(.home), keys: [.tab]),
        SnapshotScene(name: "key-down", activities: [MockData.event, MockData.timer], state: .open(.home), keys: [.tab, .down, .down]),
        SnapshotScene(name: "key-up", activities: [MockData.event, MockData.timer], state: .open(.home), keys: [.tab, .down, .down, .up]),
        SnapshotScene(name: "key-escape", activities: [MockData.timer], state: .open(.home), keys: [.escape])
    ]
}
#endif
