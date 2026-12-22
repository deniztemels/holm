import AppKit
import ColorSync

/// Finds the screen the island belongs on.
enum IslandScreens {
    /// Without a choice, or while the chosen screen is not connected, the one with the menu bar.
    static func screen(for choice: String?) -> NSScreen? {
        NSScreen.screens.first { choice != nil && $0.stableID == choice } ?? NSScreen.screens.first
    }
}

extension NSScreen {
    /// Stays the same when a screen is plugged in again, unlike the display number.
    var stableID: String? {
        guard let number = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
              let uuid = CGDisplayCreateUUIDFromDisplayID(number)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String
    }
}
