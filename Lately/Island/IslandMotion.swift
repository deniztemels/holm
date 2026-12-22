import SwiftUI

enum IslandMotion {
    /// Shared by the outline and the content that has to stay inside it.
    static func outline(isGrowing: Bool) -> Spring {
        isGrowing ? Spring(duration: 0.48, bounce: 0.24) : Spring(duration: 0.42, bounce: 0.12)
    }

    static func morph(isGrowing: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(outline(isGrowing: isGrowing))
    }

    static var page: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.42, bounce: 0.16)
    }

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
