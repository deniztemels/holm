import IslandCore
import SwiftUI

/// The battery like in the Dynamic Island of an iPhone: words on the left, a colored pane with the battery on the right.
/// It fills up when the charger is connected, and calls with a few rings when it gets low.
struct BatteryPeek: View {
    var activity: Activity
    var level: Double
    var close: () -> Void

    private var isLow: Bool { activity.kind != .powerConnected }

    var body: some View {
        TextPair(title: isLow ? "\(activity.badge ?? "") Battery" : activity.title, detail: detail)
            .lineLimit(1)
            .padding(.leading, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .modifier(OpensBatterySettings(isOn: isLow, close: close))
        if isLow { LowBattery(level: level) } else { ChargingBattery(level: level) }
    }

    private var detail: String {
        guard isLow else { return "" }
        return ProcessInfo.processInfo.isLowPowerModeEnabled ? "Low Power Mode is on" : "Click for Battery settings"
    }
}

/// Low Power Mode has no switch for other apps, so the way leads to the page that has it.
private struct OpensBatterySettings: ViewModifier {
    var isOn: Bool
    var close: () -> Void

    func body(content: Content) -> some View {
        if isOn {
            content
                .onTapGesture {
                    SystemSettings.openBattery()
                    close()
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction {
                    SystemSettings.openBattery()
                    close()
                }
        } else {
            content.accessibilityElement(children: .combine)
        }
    }
}

private struct BatteryPane<Content: View>: View {
    var color: Color
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(width: 66, height: 40)
            .background(color.opacity(0.26), in: .rect(cornerRadius: 20))
            .background(.black.opacity(0.55), in: .rect(cornerRadius: 20))
            .clipShape(.rect(cornerRadius: 20))
            .accessibilityHidden(true)
    }
}

/// The charge flows in, the number runs along and the bolt strikes at the end.
private struct ChargingBattery: View {
    var level: Double
    @State private var shown = 0.0
    @State private var hasBolt = false

    var body: some View {
        Text("\(Int((shown * 100).rounded()))%")
            .font(.system(size: 22, weight: .medium, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Color.islandBreak)
            .contentTransition(IslandMotion.reduceMotion ? .identity : .numericText(value: shown))
            .accessibilityLabel("\(Int((level * 100).rounded())) percent")
        BatteryPane(color: .islandBreak) {
            BatteryGlyph(level: shown, color: .islandBreak, width: 34)
                .overlay {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.6), radius: 1.5)
                        .scaleEffect(hasBolt ? 1 : 0.2)
                        .opacity(hasBolt ? 1 : 0)
                }
        }
        .onAppear {
            guard !IslandMotion.reduceMotion else { return (shown, hasBolt) = (level, true) }
            withAnimation(.smooth(duration: 0.9).delay(0.25)) { shown = level }
            withAnimation(.spring(duration: 0.5, bounce: 0.5).delay(0.85)) { hasBolt = true }
        }
        .onChange(of: level) { withAnimation(IslandMotion.contentIn) { shown = level } }
    }
}

private struct LowBattery: View {
    private static let width = 34.0
    private static let calls = 3

    var level: Double
    @State private var shown = 0.5
    @State private var call = 0

    private struct Ring {
        var scale = 0.3
        var opacity = 0.0
    }

    var body: some View {
        BatteryPane(color: .red) {
            BatteryGlyph(level: shown, color: .red, width: Self.width)
                .overlay(alignment: .leading) {
                    // Around what is left. A few times and not forever, because the island may stay for a while.
                    Circle()
                        .stroke(.red, lineWidth: 2.5)
                        .frame(width: 34, height: 34)
                        .keyframeAnimator(initialValue: Ring(), trigger: call) { content, ring in
                            content.scaleEffect(ring.scale).opacity(ring.opacity)
                        } keyframes: { _ in
                            KeyframeTrack(\.scale) { CubicKeyframe(1.35, duration: 1) }
                            KeyframeTrack(\.opacity) {
                                LinearKeyframe(1, duration: 0.2)
                                CubicKeyframe(0, duration: 0.8)
                            }
                        }
                        .offset(x: Self.width * max(level, 0.12) / 2 - 17)
                }
        }
        .task {
            guard !IslandMotion.reduceMotion else { return shown = level }
            // The rest runs out while one looks.
            withAnimation(.smooth(duration: 0.7).delay(0.2)) { shown = level }
            try? await Task.sleep(for: .seconds(0.5))
            while !Task.isCancelled, call < Self.calls {
                call += 1
                try? await Task.sleep(for: .seconds(1.05))
            }
        }
        .onChange(of: level) { withAnimation(IslandMotion.contentIn) { shown = level } }
    }
}
