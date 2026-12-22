import Foundation

/// Launch arguments that force states which otherwise need a system setting or other hardware.
/// Release builds ignore all of them.
enum DebugOptions {
    /// `-opaque YES` draws the island as it looks with Reduce Transparency.
    static let isOpaque = flag("opaque")
    /// `-stayInactive YES` keeps the panel from becoming key.
    static let staysInactive = flag("stayInactive")
    /// `-reduceMotion YES` behaves as if Reduce Motion was on.
    static let reducesMotion = flag("reduceMotion")

    private static func flag(_ name: String) -> Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: name)
        #else
        false
        #endif
    }
}
