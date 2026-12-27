import IslandCore
import SwiftUI

/// The battery like on an iPhone: the island only gets wider and says it in one line, with words on the left and the charge on the right.
struct BatteryPeek: View {
    nonisolated static let width = 236.0
    /// Room on each side of a camera housing, for the longest words.
    nonisolated static let side = 112.0

    var activity: Activity
    var level: Double
    /// The camera covers the middle.
    var notch: NotchGeometry?
    var close: () -> Void

    private var isLow: Bool { activity.kind != .powerConnected }

    var body: some View {
        HStack(spacing: 0) {
            Text(isLow ? "Low Battery" : activity.title)
                .font(.islandCharge)
            Spacer(minLength: notch?.width ?? 12)
            BatteryCharge(level: level, color: isLow ? .red : .islandBattery, motion: isLow ? .calls : .fills)
        }
        .lineLimit(1)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(.rect)
        .modifier(OpensBatterySettings(isOn: isLow, close: close))
    }
}

/// Low Power Mode has no switch for other apps, so the way leads to the page that has it.
private struct OpensBatterySettings: ViewModifier {
    var isOn: Bool
    var close: () -> Void

    func body(content: Content) -> some View {
        if isOn {
            content
                .onTapGesture(perform: open)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Opens Battery settings")
                .accessibilityAction { open() }
        } else {
            content.accessibilityElement(children: .combine)
        }
    }

    private func open() {
        SystemSettings.openBattery()
        close()
    }
}

/// How full something is, as a number and a battery of the same height. The number stands still, only the battery moves.
struct BatteryCharge: View {
    enum Motion {
        /// The charge flows in once.
        case fills
        /// What is left dims and comes back a few times.
        case calls
    }

    var level: Double
    var color: Color
    var motion: Motion
    @State private var shown = 0.0
    @State private var isDim = false

    var body: some View {
        HStack(spacing: 6) {
            Text(level, format: .percent.precision(.fractionLength(0)))
                .font(.islandCharge)
                .monospacedDigit()
                .foregroundStyle(color)
            BatteryGlyph(level: shown, color: color, width: 25, chargeOpacity: isDim ? 0.3 : 1)
        }
        .task {
            guard !IslandMotion.reduceMotion, motion == .fills else { shown = level; return await call() }
            withAnimation(.smooth(duration: 1.1).delay(0.2)) { shown = level }
        }
        .onChange(of: level) { withAnimation(IslandMotion.contentIn) { shown = level } }
    }

    private func call() async {
        guard !IslandMotion.reduceMotion, motion == .calls else { return }
        // The island opens first.
        try? await Task.sleep(for: .seconds(0.6))
        for _ in 0..<6 where !Task.isCancelled {
            withAnimation(.easeInOut(duration: 0.55)) { isDim.toggle() }
            try? await Task.sleep(for: .seconds(0.55))
        }
    }
}
