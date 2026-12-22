import IslandCore
import SwiftUI

/// The closed island: what it is on the left, how it stands on the right, or nothing at all.
struct ClosedView: View {
    var model: IslandModel

    var body: some View {
        Button { model.open() } label: {
            HStack(spacing: 0) {
                if let activity = model.activities.first {
                    if let notch = model.notch {
                        // The camera covers the middle.
                        leading(activity)
                            .frame(width: NotchGeometry.sideWidth)
                        Spacer(minLength: notch.width)
                        trailing(activity)
                            .minimumScaleFactor(0.8)
                            .frame(width: NotchGeometry.sideWidth)
                    } else {
                        leading(activity)
                        Spacer(minLength: 8)
                        trailing(activity)
                    }
                }
            }
            .lineLimit(1)
            .padding(.leading, model.notch == nil ? 7 : 0)
            .padding(.trailing, model.notch == nil ? 11 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(SquishyButtonStyle(motion: model.motion))
        .accessibilityLabel("Lately")
        .accessibilityValue(model.activities.first.map { "\($0.title), \($0.detail)" } ?? "All clear")
        .accessibilityHint("Opens the island")
    }

    private func leading(_ activity: Activity) -> some View {
        ClosedSymbol(activity: activity)
    }

    @ViewBuilder private func trailing(_ activity: Activity) -> some View {
        if activity.kind == .music {
            WaveformView(isPlaying: true, color: model.music.tint)
                .frame(width: 18, height: 12)
        } else {
            ClosedText(activity: activity, isNarrow: model.notch != nil)
        }
    }
}

/// The whole island gives way under the finger, not only its content.
private struct SquishyButtonStyle: ButtonStyle {
    var motion: FluidMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(motion.pressScale, anchor: .top)
            // Moving the outline while SwiftUI is still updating loses the change.
            .onChange(of: configuration.isPressed) { _, isPressed in Task { motion.setPressed(isPressed) } }
    }
}

/// The second activity, split off like the small island of an iPhone.
struct ClosedBubble: View {
    var model: IslandModel
    var activity: Activity

    var body: some View {
        Button(action: model.openSecond) {
            ClosedSymbol(activity: activity)
                .frame(width: IslandLayout.bubbleWidth, height: model.layout.height)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(activity.title)
        .accessibilityHint("Opens the island")
    }
}
