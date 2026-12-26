import IslandCore
import SwiftUI

/// The closed island: what it is on the left, how it stands on the right, or nothing at all.
/// Around a camera housing a second activity takes the right side, because a bubble beside it would cover the menu bar.
struct ClosedView: View {
    var model: IslandModel

    var body: some View {
        // Not the width of the layout, which is already that of the open island while this one leaves.
        let width = model.resting.first.map(ClosedMetrics.width) ?? 0
        let isAlone = model.resting.first.map(ClosedMetrics.isAlone) ?? false
        Button { model.open() } label: {
            ZStack {
                if let lock = model.lock {
                    ClosedLock(isOpen: lock == .open)
                        .frame(width: model.notch == nil ? nil : NotchGeometry.sideWidth)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: model.notch == nil ? .center : .leading)
                        .transition(.blurReplace)
                } else {
                    HStack(spacing: 0) {
                        if let activity = model.resting.first {
                            if let notch = model.notch {
                                let side = ClosedMetrics.side(for: activity, hasSecond: model.second != nil)
                                // The camera covers the middle.
                                leading(activity)
                                    .frame(width: side)
                                Spacer(minLength: notch.width)
                                Group {
                                    if let second = model.second {
                                        // A song has its waves on this side, whether it is the first or the second.
                                        if second.kind == .music { waves } else { ClosedSymbol(activity: second) }
                                    } else {
                                        trailing(activity)
                                            .minimumScaleFactor(0.8)
                                            .padding(.horizontal, 4)
                                    }
                                }
                                .frame(width: side)
                            } else {
                                leading(activity)
                                Spacer(minLength: 0)
                                trailing(activity)
                                    .modifier(ClearOfCover(model: model, leading: ClosedMetrics.leading + ClosedMetrics.symbol + ClosedMetrics.spacing - width / 2, trailing: width / 2 - ClosedMetrics.trailing, distance: ClosedMetrics.spacing - 1))
                            }
                        }
                    }
                    .lineLimit(1)
                    .padding(.leading, model.notch != nil ? 0 : isAlone ? (ClosedMetrics.alone - ClosedMetrics.symbol) / 2 : ClosedMetrics.leading)
                    .padding(.trailing, model.notch == nil ? ClosedMetrics.trailing : 0)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.blurReplace)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(SquishyButtonStyle(motion: model.motion))
        .accessibilityLabel("Holm")
        .accessibilityValue(model.resting.first.map { "\($0.title), \($0.detail)" } ?? "All clear")
        .accessibilityHint("Opens the island")
        .accessibilityActions {
            if model.notch != nil, let second = model.second { Button(second.title, action: model.openSecond) }
        }
    }

    private func leading(_ activity: Activity) -> some View {
        ClosedSymbol(activity: activity)
    }

    @ViewBuilder private func trailing(_ activity: Activity) -> some View {
        if activity.kind == .music {
            waves
        } else {
            ClosedText(activity: activity, isNarrow: model.notch != nil)
        }
    }

    private var waves: some View { ClosedWaves(color: model.music.tint) }
}

private struct ClosedWaves: View {
    var color: NSColor?

    var body: some View {
        WaveformView(isPlaying: true, color: color)
            .frame(width: ClosedMetrics.waveform.width, height: ClosedMetrics.waveform.height)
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
            HStack(spacing: ClosedMetrics.spacing) {
                ClosedSymbol(activity: activity)
                if activity.kind == .music {
                    ClosedWaves(color: model.music.tint)
                        .modifier(OnceSplit(motion: model.motion))
                }
            }
            .frame(width: activity.kind == .music ? IslandLayout.Bubble.music : IslandLayout.Bubble.small, height: IslandLayout.minimumTarget.height)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(activity.title)
        .accessibilityHint("Opens the island")
    }
}

/// Comes when the bubble has nearly let go. Before that the cover is still on its way across this place.
private struct OnceSplit: ViewModifier {
    var motion: FluidMotion

    func body(content: Content) -> some View {
        content.opacity(((motion.split.value - 70) / 30).clamped(to: 0...1))
    }
}
