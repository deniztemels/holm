import AppKit

/// Small taps under the finger. macOS leaves them out where the trackpad cannot do them.
enum Haptics {
    /// Something moved to its next place.
    static func turn() { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }

    /// A level passed a step or reached its end.
    static func step() { NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now) }
}
