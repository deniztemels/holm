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
            .overlay(alignment: .topLeading) {
                if let listener {
                    MicrophoneDot()
                        .offset(x: dotCenter.x - MicrophoneDot.size / 2, y: dotCenter.y - MicrophoneDot.size / 2)
                        .transition(.scale.combined(with: .opacity))
                        .id(listener)
                }
            }
            .animation(IslandMotion.contentIn, value: listener)
            .contentShape(.rect)
        }
        .buttonStyle(SquishyButtonStyle(motion: model.motion))
        .accessibilityLabel("Lately")
        .accessibilityValue(standing)
        .accessibilityHint("Opens the island")
    }

    private var listener: String? {
        // An empty island beside a camera housing has no room of its own. macOS shows its own dot anyway.
        guard model.preferences.shows(.devices), model.notch == nil || !model.activities.isEmpty else { return nil }
        return model.microphone.listener
    }

    /// Between the symbol and the text, or in the middle of an empty island.
    private var dotCenter: CGPoint {
        let layout = model.layout
        if model.activities.isEmpty { return CGPoint(x: IslandLayout.minimumTarget.width / 2, y: layout.height / 2) }
        return CGPoint(x: model.notch == nil ? 37 : NotchGeometry.sideWidth - 5, y: layout.height / 2)
    }

    private var standing: String {
        let activity = model.activities.first.map { "\($0.title), \($0.detail)" } ?? "All clear"
        return listener.map { "\(activity). \($0) is using the microphone" } ?? activity
    }

    private func leading(_ activity: Activity) -> some View {
        ClosedSymbol(activity: activity, ringTravels: model.showsRing)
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

/// Somebody listens. In the color that macOS uses for it.
private struct MicrophoneDot: View {
    static let size = 6.0

    var body: some View {
        Circle()
            .fill(.orange)
            .frame(width: Self.size, height: Self.size)
            .shadow(color: .orange.opacity(0.8), radius: 3)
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
            ClosedSymbol(activity: activity, ringTravels: model.showsRing)
                .frame(width: IslandLayout.bubbleWidth, height: model.layout.height)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(activity.title)
        .accessibilityHint("Opens the island")
    }
}
