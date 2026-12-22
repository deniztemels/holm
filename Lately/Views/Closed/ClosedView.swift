import IslandCore
import SwiftUI

/// The closed island: what it is on the left, how it stands on the right, or nothing at all.
struct ClosedView: View {
    var model: IslandModel

    var body: some View {
        // Not the width of the layout, which is already that of the open island while this one leaves.
        let width = model.activities.first.map(ClosedMetrics.width) ?? 0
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
                        Spacer(minLength: 0)
                        trailing(activity)
                            .modifier(ClearOfCover(model: model, leading: ClosedMetrics.leading + ClosedMetrics.symbol + ClosedMetrics.spacing - width / 2, trailing: width / 2 - ClosedMetrics.trailing, distance: ClosedMetrics.spacing - 1))
                    }
                }
            }
            .lineLimit(1)
            .padding(.leading, model.notch == nil ? ClosedMetrics.leading : 0)
            .padding(.trailing, model.notch == nil ? ClosedMetrics.trailing : 0)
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
                .frame(width: ClosedMetrics.waveform.width, height: ClosedMetrics.waveform.height)
        } else {
            ClosedText(activity: activity, isNarrow: model.notch != nil)
        }
    }
}

/// The content gives way together with the outline.
private struct SquishyButtonStyle: ButtonStyle {
    var motion: FluidMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(motion.pressScale, anchor: .top)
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
