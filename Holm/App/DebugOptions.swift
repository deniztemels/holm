import Foundation
import IslandCore

/// Launch arguments that force states which otherwise need a system setting or other hardware.
/// Release builds ignore all of them.
enum DebugOptions {
    /// `-opaque YES` draws the island as it looks with Reduce Transparency.
    static let isOpaque = flag("opaque")
    /// `-stayInactive YES` keeps the panel from becoming key.
    static let staysInactive = flag("stayInactive")
    /// `-reduceMotion YES` behaves as if Reduce Motion was on.
    static let reducesMotion = flag("reduceMotion")
    /// `-highContrast YES` draws the island as it looks with Increase Contrast.
    static let hasHighContrast = flag("highContrast")
    /// `-pretendSound YES` moves the waves with a made-up beat that nobody hears, instead of listening.
    static let pretendsSound = flag("pretendSound")

    /// `-simulateNotch 200x32` behaves as if the screen had a camera housing of that size.
    static let simulatedNotch: NotchGeometry? = {
        #if DEBUG
        UserDefaults.standard.string(forKey: "simulateNotch").flatMap { NotchGeometry($0) }
        #else
        nil
        #endif
    }()

    private static func flag(_ name: String) -> Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: name)
        #else
        false
        #endif
    }
}
