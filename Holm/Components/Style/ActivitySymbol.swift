import IslandCore
import SwiftUI

extension Activity {
    /// The end of a focus already has the color of the break it leads to.
    var tint: Color {
        if isStay { return .islandStay }
        return switch action {
        case .startBreak: .islandBreak
        // Nobody hears anything, so the color of the microphone is gone.
        case .unmuteMicrophone where kind == .microphone: .white
        default: kind.tint
        }
    }
}

extension Activity.Kind {
    var symbol: String {
        switch self {
        case .agentWaiting: "hand.raised.fill"
        case .timerFinished: "bell.fill"
        case .eventSoon: "calendar"
        case .reminderDue: "list.bullet"
        case .batteryCritical: "battery.0percent"
        case .systemStrained: "gauge.with.dots.needle.100percent"
        case .timerRunning: "timer"
        case .stopwatch: "stopwatch.fill"
        case .breakRunning: "cup.and.saucer.fill"
        case .agentRunning: "terminal.fill"
        case .agentFinished: "checkmark.circle.fill"
        case .camera: "video.fill"
        case .microphone: "mic.fill"
        case .music: "music.note"
        case .awake: "lightbulb.fill"
        case .powerConnected: "bolt.fill"
        case .batteryLow: "battery.25percent"
        case .outputConnected: "headphones"
        case .screenshotTaken: "photo"
        case .connectionLost: "wifi.slash"
        case .connectionBack: "wifi"
        case .diskConnected: "externaldrive.fill"
        case .diskEjected: "eject.fill"
        case .stay: "lock.fill"
        case .downloading, .downloadFinished: "arrow.down.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .timerRunning, .timerFinished, .stopwatch: .islandTimer
        case .breakRunning: .islandBreak
        case .eventSoon, .reminderDue: .islandCalendar
        case .agentWaiting, .agentRunning, .agentFinished: .islandAgent
        case .batteryCritical, .batteryLow: .red
        case .systemStrained, .awake: .islandWarning
        case .camera: .islandCamera
        case .microphone: .islandMicrophone
        case .music: .primary
        case .connectionLost: .islandWarning
        case .diskConnected, .diskEjected: .white
        case .stay: .islandStay
        case .powerConnected: .islandBattery
        case .connectionBack: .islandBreak
        case .outputConnected: .islandSound
        case .screenshotTaken, .downloading, .downloadFinished: .islandShelf
        }
    }

    /// Something waits for the user, so its symbol moves until they react.
    var isCalling: Bool { self == .timerFinished || self == .agentWaiting }
}
