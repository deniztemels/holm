import IslandCore
import SwiftUI

extension Activity {
    /// The end of a focus already has the color of the break it leads to.
    var tint: Color { action == .startBreak ? .islandBreak : kind.tint }
}

extension Activity.Kind {
    var symbol: String {
        switch self {
        case .agentWaiting: "hand.raised.fill"
        case .timerFinished: "bell.fill"
        case .eventSoon: "calendar"
        case .batteryCritical: "battery.0percent"
        case .systemStrained: "gauge.with.dots.needle.100percent"
        case .timerRunning: "timer"
        case .breakRunning: "cup.and.saucer.fill"
        case .agentRunning: "terminal.fill"
        case .agentFinished: "checkmark.circle.fill"
        case .music: "music.note"
        case .powerConnected: "bolt.fill"
        case .outputConnected: "headphones"
        case .screenshotTaken: "photo"
        }
    }

    var tint: Color {
        switch self {
        case .timerRunning, .timerFinished: .islandTimer
        case .breakRunning: .islandBreak
        case .eventSoon: .islandCalendar
        case .agentWaiting, .agentRunning, .agentFinished: .islandAgent
        case .batteryCritical: .red
        case .systemStrained: .islandWarning
        case .music: .primary
        case .powerConnected: .islandBreak
        case .outputConnected: .islandSound
        case .screenshotTaken: .islandShelf
        }
    }

    /// Something waits for the user, so its symbol moves until they react.
    var isCalling: Bool { self == .timerFinished || self == .agentWaiting }

    var name: String {
        switch self {
        case .agentWaiting: "Claude needs you"
        case .timerFinished: "Finished timers"
        case .eventSoon: "Upcoming events"
        case .batteryCritical: "Low battery"
        case .systemStrained: "System problems"
        case .timerRunning: "Running timers"
        case .breakRunning: "Running breaks"
        case .agentRunning: "Claude working"
        case .agentFinished: "Claude finished"
        case .music: "Music"
        case .powerConnected: "Charger"
        case .outputConnected: "Sound output"
        case .screenshotTaken: "Screenshots"
        }
    }
}
