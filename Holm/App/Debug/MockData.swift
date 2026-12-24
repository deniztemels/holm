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
        func event(_ title: String, _ start: Date, _ hours: Double, _ color: NSColor, place: String? = nil, isAllDay: Bool = false, link: String? = nil) -> CalendarEvent {
            let color = color.usingColorSpace(.sRGB)!
            return CalendarEvent(
                id: title + "\(start)", title: title, location: place, start: start, end: start + hours * 3600, isAllDay: isAllDay,
                meetingLink: link.flatMap(URL.init), color: .init(red: color.redComponent, green: color.greenComponent, blue: color.blueComponent)
            )
        }
        return [
            event("CS 300", .now - 1200, 1, .systemOrange, place: "FENS G077", link: "https://zoom.us/j/1"),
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
    static let covers = [cover([.systemOrange, .systemPurple], "sun.horizon.fill"), cover([.systemTeal, .systemIndigo], "moon.stars.fill")]
    static let music = song.activities[0]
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

    static func fillControls(on model: IslandModel) {
        model.audio.show(outputs, volume: 0.62, battery: 0.52)
        model.system.show(reading, battery: BatteryState(level: 0.68, isPluggedIn: true))
    }

    static let film = SnapshotScene(name: "film")
}
#endif
