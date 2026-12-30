import IslandCore
import SwiftUI

/// Every subject has its own light color, bright enough for text on black. Sound and music stay white.
extension Color {
    static let islandTimer = Color(red: 1, green: 0.71, blue: 0.27)
    static let islandBreak = Color(red: 0.36, green: 0.87, blue: 0.5)
    /// The green of a battery that charges on an iPhone.
    static let islandBattery = Color(red: 0.19, green: 0.82, blue: 0.35)
    static let islandCalendar = Color(red: 1, green: 0.42, blue: 0.4)
    /// The system's own second level is too faint for clear glass.
    static let islandSecondary = Color.white.opacity(0.7)
    static let islandAgent = Color(red: 0.73, green: 0.61, blue: 1)
    /// Staying in one app. A dim blue of the night, because nothing here asks for attention.
    static let islandStay = Color(red: 0.64, green: 0.68, blue: 1)
    static let islandShelf = Color(red: 0.4, green: 0.74, blue: 1)
    static let islandClipboard = Color(red: 0.42, green: 0.86, blue: 0.86)
    static let islandSound = Color.white
    /// The orange that macOS and iPhones use for it.
    /// The green of the light beside the camera.
    static let islandCamera = Color(red: 0.24, green: 0.86, blue: 0.36)
    static let islandMicrophone = Color(red: 1, green: 0.58, blue: 0.1)
    static let islandWarning = Color(red: 1, green: 0.85, blue: 0.3)

    /// Green like on an iPhone, and red once it has to be charged.
    static func battery(_ level: Double) -> Color { level <= HeadphoneBattery.low ? .red : .islandBattery }

    init(_ color: CalendarEvent.RGB) {
        self.init(red: color.red, green: color.green, blue: color.blue)
    }
}

extension Pomodoro.Phase {
    var color: Color { isBreak ? .islandBreak : .islandTimer }

    var name: String {
        switch self {
        case .focus: "Focus"
        case .shortBreak: "Break"
        case .longBreak: "Long break"
        }
    }
}
