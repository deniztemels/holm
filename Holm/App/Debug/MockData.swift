#if DEBUG
import AppKit
import IslandCore

/// Made-up activities for pictures and the demo menu. Never part of a release build.
enum MockData {
    static let timer = Activity(
        id: "mock-timer", kind: .timerRunning, title: "Focus",
        start: .now - 600, end: .now + 900, deadline: .now + 900, action: .pauseTimer
    )
    static let finished = Activity(
        id: "mock-finished", kind: .timerFinished, title: "Time is up", detail: "25 min timer", action: .stopTimer
    )
    static let event = Activity(
        id: "mock-event", kind: .eventSoon, title: "CS 300", detail: "FENS G077",
        start: .now - 60, end: .now + 1000, deadline: .now + 700, action: .join(URL(string: "https://zoom.us/j/1")!)
    )
    static let outputs = [
        AudioOutput(id: 1, name: "AirPods Pro", symbol: "airpods.pro"),
        AudioOutput(id: 2, name: "MacBook Speakers", symbol: "laptopcomputer"),
        AudioOutput(id: 3, name: "Studio Display", symbol: "display")
    ]
    static let reading = SystemReading(processor: 0.26, memory: 0.74, disk: 0.96)
    static let week: [CalendarEvent] = {
        let today = Calendar.current.startOfDay(for: .now)
        func event(_ title: String, _ start: Date, _ hours: Double, _ color: NSColor, place: String? = nil, isAllDay: Bool = false, link: String? = nil, details: CalendarEvent.Details = .init()) -> CalendarEvent {
            let color = color.usingColorSpace(.sRGB)!
            return CalendarEvent(
                id: title + "\(start)", title: title, location: place, start: start, end: start + hours * 3600, isAllDay: isAllDay,
                meetingLink: link.flatMap(URL.init), color: .init(red: color.redComponent, green: color.greenComponent, blue: color.blueComponent), details: details
            )
        }
        return [
            event(
                "CS 300", .now - 1200, 1, .systemOrange, place: "FENS G077", link: "https://zoom.us/j/1",
                details: .init(calendar: "University", notes: "Bring the printed homework.\n\nThe quiz covers chapters 4 to 6.", people: 24, repeats: true)
            ),
            event("Gym", .now + 5400, 1, .systemGreen),
            event("Dinner", .now + 9000, 2, .systemPurple, place: "Karaköy"),
            event("MATH 201", today + 24 * 3600 + 32400, 2, .systemBlue, place: "FASS 1097"),
            event("Holiday", today + 3 * 24 * 3600, 24, .systemRed, isAllDay: true),
            event("MATH 201", today + 3 * 24 * 3600 + 32400, 2, .systemBlue, place: "FASS 1097"),
            event("Lunch", today + 3 * 24 * 3600 + 43200, 1, .systemGreen),
            event("Study group", today + 3 * 24 * 3600 + 54000, 2, .systemPurple),
            event("Cinema", today + 3 * 24 * 3600 + 72000, 2, .systemTeal)
        ]
    }()

    static func exam(_ title: String, in days: Int, _ color: NSColor) -> EventCountdown {
        let start = Calendar.current.date(byAdding: .day, value: days, to: Calendar.current.startOfDay(for: .now))! + 9 * 3600
        return EventCountdown(CalendarEvent(id: title, title: title, start: start, end: start + 7200, color: .init(color)))
    }

    static let reminders: [Reminder] = {
        let today = Calendar.current.startOfDay(for: .now)
        let blue = CalendarEvent.RGB(red: 0.2, green: 0.6, blue: 1)
        return [
            Reminder(id: "late", title: "Send the lab report", due: today - 6 * 3600, hasTime: true, color: .init(red: 1, green: 0.62, blue: 0.2)),
            Reminder(id: "day", title: "Water the plants", due: today, hasTime: false, color: blue),
            Reminder(id: "soon", title: "Call the dentist about the appointment next Friday", due: .now + 1800, hasTime: true, color: blue)
        ]
    }()

    private nonisolated static let apps = ["Notes": "com.apple.Notes", "Safari": "com.apple.Safari", "Messages": "com.apple.MobileSMS", "Terminal": "com.apple.Terminal"]
    static let clipboard: ClipboardHistory = {
        func text(_ text: String, _ source: String) -> ClipboardItem { ClipboardItem(content: .text(text), parts: [["a": Data(text.utf8)]], source: source, app: apps[source]) }
        var history = ClipboardHistory()
        history.add(text("TR00 0000 0000 0000 0000 0000 00", "Notes"))
        history.togglePin(history.items[0].id)
        history.add(text("ssh -L 8080:localhost:80 server", "Terminal"))
        history.add(ClipboardItem(content: .files([files[3]]), parts: [["a": Data([1])]], source: "Finder"))
        history.add(ClipboardItem(content: .link("https://developer.apple.com/design/human-interface-guidelines"), parts: [["a": Data([2])]], source: "Safari", app: apps["Safari"]))
        history.add(text("Meeting notes: ship the island, then sleep for a very long time", "Notes"))
        history.add(text("Rüya", "Safari"))
        return history
    }()

    static func watch(laps: Int = 0, isPaused: Bool = false) -> Stopwatch {
        let now = Date.now, lengths = [21.4, 19.87, 23.06, 20.51, 22.2, 24.9]
        var watch = Stopwatch(startingAt: now - 187.4)
        var end = -187.4
        for length in lengths.prefix(laps) {
            end += length
            watch.endLap(at: now + end)
        }
        if isPaused { watch.pause(at: now) }
        return watch
    }

    static func countdown(_ minutes: Int, left: Double) -> CountdownTimer {
        CountdownTimer(minutes: minutes, startingAt: .now - (Double(minutes) * 60 - left))
    }

    static func pomodoro(step: Int) -> Pomodoro {
        var pomodoro = Pomodoro(plan: .classic)
        for _ in 0..<step { pomodoro.advance() }
        return pomodoro
    }

    static let agent = AgentRecord(session: "mock", state: .waiting, folder: "holm", updated: .now).activity
    static let working = AgentRecord(session: "mock", state: .running, folder: "holm", updated: .now).activity
    static let done = AgentRecord(session: "mock", state: .finished, folder: "holm", updated: .now).activity
    static let song = PlayerState(player: .spotify, title: "Slow Horizon", artist: "Neon Harbor", isPlaying: true, duration: 251, position: 26)
    static let nextSong = PlayerState(player: .spotify, title: "Paper Lanterns", artist: "Mira Vale", isPlaying: true, duration: 214, position: 0)
    /// Written for these pictures. Real lyrics belong to somebody.
    static let lyrics = Lyrics(lrc: """
    [00:08.00]The harbor keeps one window lit
    [00:12.00]Paper boats beneath the pier
    [00:17.00]Count the lanterns, let them drift
    [00:22.00]Slow horizon, drawing near and never quite as far away as it had looked from here
    [00:27.00]Bir ışık kalır kıyıda
    [00:31.00]Hold the morning by its sleeve
    [00:36.00]
    [00:52.00]Every tide that learned my name
    [00:57.00]Left a letter on the sand
    [01:02.00]Slow horizon, stay the same
    [01:07.00]Fold the evening in your hand
    """)
    /// A real song for the README. Its cover and its words are not part of the project and come with `-cover <file> -lyrics <file>`.
    static let posterSong = PlayerState(player: .spotify, title: "Starboy", artist: "The Weeknd", isPlaying: true, duration: 230, position: 91.5)
    static let posterCover = UserDefaults.standard.string(forKey: "cover").flatMap(NSImage.init(contentsOfFile:)) ?? covers[0]
    static let posterLyrics = UserDefaults.standard.string(forKey: "lyrics").flatMap { try? String(contentsOfFile: $0, encoding: .utf8) }.map(Lyrics.init(lrc:)) ?? lyrics
    static let posterClipboard: ClipboardHistory = {
        var history = ClipboardHistory()
        for (text, source) in [
            ("221B Baker Street, London", "Notes"), ("git switch main", "Terminal"), ("#1DB954", "Safari"),
            ("Two flat whites and a croissant", "Messages"), ("Meeting notes: ship the island, then sleep", "Notes")
        ] {
            history.add(ClipboardItem(content: .text(text), parts: [["a": Data(text.utf8)]], source: source, app: apps[source]))
            if text.hasPrefix("221B") { history.togglePin(history.items[0].id) }
        }
        history.add(ClipboardItem(content: .link("https://developer.apple.com/design/human-interface-guidelines"), parts: [["a": Data([2])]], source: "Safari", app: apps["Safari"]))
        return history
    }()

    static let covers = [cover([.systemOrange, .systemPurple], "sun.horizon.fill"), cover([.systemTeal, .systemIndigo], "moon.stars.fill")]
    static let music = song.activities[0]
    static let disk = Disk(url: URL(filePath: "/Volumes/USB STICK"), name: "USB STICK", free: 27_400_000_000)
    static let download = Activity(id: "download", kind: .downloading, title: "Nature Documentary 4K.mov", detail: "1.3 GB of 3.1 GB", badge: "42%")
    /// A real app, file and folder, plus one that does not exist.
    static let files = [
        Bundle.main.bundleURL,
        Bundle.main.bundleURL.appending(path: "Contents/Info.plist"),
        Bundle.main.bundleURL.appending(path: "Contents/MacOS", directoryHint: .isDirectory),
        URL(filePath: "/tmp/Lecture Notes Week 12 Final Version.pdf")
    ]
    private static func cover(_ colors: [NSColor], _ symbol: String) -> NSImage {
        NSImage(size: CGSize(width: 300, height: 300), flipped: false) { rect in
            NSGradient(colors: colors)?.draw(in: rect, angle: -60)
            let style = NSImage.SymbolConfiguration(pointSize: 120, weight: .bold).applying(.init(paletteColors: [.white]))
            NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(style)?
                .draw(in: rect.insetBy(dx: 70, dy: 80))
            return true
        }
    }

    static func play(on model: IslandModel) {
        model.audio.show(outputs, volume: 0.62, battery: 0.52)
        model.music.show(song, image: covers[0])
    }

    static func playPoster(on model: IslandModel) {
        model.audio.show(outputs, volume: 0.62, battery: 0.52)
        model.preferences.showsLyrics = true
        model.lyrics.show(posterLyrics, for: posterSong)
        model.music.show(posterSong, image: posterCover)
    }

    static func fillControls(on model: IslandModel) {
        model.audio.show(outputs, volume: 0.62, battery: 0.52)
        model.system.show(reading, battery: BatteryState(level: 0.68, isPluggedIn: true))
    }

    static let film = SnapshotScene(name: "film")
}
#endif
