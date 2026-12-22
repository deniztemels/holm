import SwiftUI

enum IslandMotion {
    static var control: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.32, bounce: 0.2)
    }

    static var contentIn: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.45, bounce: 0.15)
    }

    static var contentOut: Animation { .easeOut(duration: 0.12) }

    static var reduceMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || DebugOptions.reducesMotion
    }
}
