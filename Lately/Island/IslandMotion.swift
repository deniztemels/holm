import SwiftUI

enum IslandMotion {
    /// Shared by the outline and the content that has to stay inside it.
    static func outline(isGrowing: Bool) -> Spring {
        isGrowing ? Spring(duration: 0.48, bounce: 0.24) : Spring(duration: 0.42, bounce: 0.12)
    }

    /// A page that was let go. Continues with the speed of the fingers.
    static let paging = Spring(duration: 0.4, bounce: 0.1)

    static func morph(isGrowing: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(outline(isGrowing: isGrowing))
    }

    static var page: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.42, bounce: 0.16)
    }

    /// The tabs below the island and the drop that marks the current one.
    static var tab: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.44, bounce: 0.22)
    }

    static var control: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.32, bounce: 0.2)
    }

    /// A finger pushes at once, and what it pushed comes back softly.
    static var press: Animation { .easeOut(duration: 0.1) }

    static var release: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.4, bounce: 0.35)
    }

    static var contentIn: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.45, bounce: 0.15)
    }

    static var contentOut: Animation { .easeOut(duration: 0.12) }

    static var reduceMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || DebugOptions.reducesMotion
    }
}
