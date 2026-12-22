#if DEBUG
import Foundation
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
        AudioOutput(id: 1, name: "Headphones", symbol: "headphones"),
        AudioOutput(id: 2, name: "MacBook Speakers", symbol: "laptopcomputer"),
        AudioOutput(id: 3, name: "Studio Display", symbol: "display")
    ]
    static let reading = SystemReading(processor: 0.26, memory: 0.74, disk: 0.96)
    static let lecture = CalendarEvent(
        id: "lecture", title: "MATH 201", location: "FASS 1097", start: .now + 5400, end: .now + 9000
    )
    static let agent = AgentRecord(session: "mock", state: .waiting, folder: "lately", updated: .now).activity
    static let working = AgentRecord(session: "mock", state: .running, folder: "lately", updated: .now).activity
    static let done = AgentRecord(session: "mock", state: .finished, folder: "lately", updated: .now).activity
    static let song = PlayerState(player: .spotify, title: "Slow Horizon", artist: "Neon Harbor", isPlaying: true)
    static let music = song.activities[0]
    /// Real files of this app, plus one that does not exist.
    static let files = [
        Bundle.main.bundleURL,
        Bundle.main.bundleURL.appending(path: "Contents/Info.plist"),
        URL(filePath: "/tmp/Lecture Notes Week 12 Final Version.pdf")
    ]
    static let film = SnapshotScene(name: "film", activities: [timer, music])
}
#endif
