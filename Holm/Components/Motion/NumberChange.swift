import SwiftUI

extension Text {
    /// One number fades into the next. Never `numericText`: it makes new fonts for every step of every change, and macOS keeps
    /// them all. Ten changes cost seven megabytes that never came back, and a day full of numbers never ended.
    func fadesBetweenNumbers() -> some View {
        contentTransition(IslandMotion.reduceMotion ? .identity : .opacity)
    }
}
