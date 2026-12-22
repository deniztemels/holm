import IslandCore
import SwiftUI

/// Elapsed time, a bar to drag, and the time left.
struct TrackBar: View {
    var progress: TrackProgress
    var seek: (Double) -> Void
    @State private var width = 1.0
    /// Set while the pointer holds the bar.
    @State private var dragged: Double?
    @State private var isHovered = false

    private var height: Double { isHovered || dragged != nil ? 10 : 7 }

    var body: some View {
        // Only counts while the panel is open and something plays.
        TimelineView(.animation(minimumInterval: 0.5, paused: !progress.isPlaying)) { context in
            let position = dragged ?? progress.position(at: context.date)
            HStack(spacing: 12) {
                time(TrackProgress.clock(position))
                bar(at: position / progress.duration)
                time("-" + TrackProgress.clock(progress.duration - position))
            }
        }
        .accessibilityRepresentation {
            Slider(value: Binding { progress.position(at: .now) } set: { seek($0) }, in: 0...progress.duration) { Text("Position") }
        }
    }

    private func time(_ text: String) -> some View {
        Text(text)
            .font(.islandDetail)
            .monospacedDigit()
            .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText())
            // Under the pointer the digits have to keep up with it.
            .animation(IslandMotion.reduceMotion || dragged != nil ? nil : .snappy(duration: 0.25), value: text)
            .foregroundStyle(Color.islandSecondary)
            .fixedSize()
    }

    private func bar(at value: Double) -> some View {
        Capsule()
            .fill(.controlFill(.hovered))
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(.controlFill(.strong))
                    .frame(width: LevelGeometry(length: width, thickness: height).fillLength(for: value))
            }
            .frame(height: height)
            // Another track or a jump. Counting on needs no animation.
            .animation(dragged == nil ? IslandMotion.contentIn : nil, value: progress)
            .frame(height: 28)
            .contentShape(.rect)
            .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
            .onHover { hovering in withAnimation(IslandMotion.control) { isHovered = hovering } }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let level = LevelGeometry.clamp(value.location.x / width)
                        // Only the ends, because the way between them has no steps.
                        if let dragged, level <= 0 || level >= 1, level * progress.duration != dragged { Haptics.step() }
                        // The first touch glides to the pointer, and from then on the bar sticks to it.
                        withAnimation(dragged == nil ? .snappy(duration: 0.2) : nil) { dragged = level * progress.duration }
                    }
                    .onEnded { value in
                        seek(LevelGeometry.clamp(value.location.x / width) * progress.duration)
                        withAnimation(IslandMotion.control) { dragged = nil }
                    }
            )
    }
}
