import IslandCore
import SwiftUI

/// The words beside the battery. The battery itself travels above all states, like a cover.
struct BatteryPeek: View {
    var activity: Activity
    var level: Double
    var motion: FluidMotion
    var notch: NotchGeometry?
    var close: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Color.clear
                .frame(width: BatteryPlace.large * BatteryPlace.outline, height: BatteryPlace.large / 2)
                .padding(.leading, BatteryPlace.inset - 10)
            // The number on the right says how much is left already.
            TextPair(title: activity.title, detail: activity.kind == .batteryCritical ? "" : activity.detail)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(level, format: .percent.precision(.fractionLength(0)))
                .font(.islandTitle)
                .monospacedDigit()
                .foregroundStyle(activity.kind.tint)
                .padding(.trailing, 12)
        }
        .modifier(BesideBattery(motion: motion, notch: notch))
        .frame(maxHeight: .infinity)
        .contentShape(.rect)
        .modifier(OpensBatterySettings(isOn: activity.kind != .powerConnected, close: close))
    }
}

/// The words wait until the battery has moved out of their way.
private struct BesideBattery: ViewModifier {
    var motion: FluidMotion
    var notch: NotchGeometry?

    func body(content: Content) -> some View {
        content.opacity(BatteryPlace(at: motion.height.value, notch: notch).room)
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

/// Stands alone in the small island first. When the island grows, it moves aside and makes room for the words.
struct TravellingBattery: View {
    var activity: Activity
    var level: Double
    var isAlone: Bool
    var motion: FluidMotion
    var notch: NotchGeometry?
    @State private var bolt = BatteryBolt.waiting

    var body: some View {
        // Tied to the outline and not to a clock, so both arrive together, however the island moves.
        let place = BatteryPlace(at: motion.height.value, notch: notch)
        BatteryGlyph(level: level, color: activity.kind.tint, width: place.width, bolt: activity.kind == .powerConnected ? bolt : nil)
            .offset(x: place.center, y: max(motion.gap.value, 0) + place.middle - place.width / 4)
            .task(id: isAlone) {
                guard !isAlone else { return }
                guard !IslandMotion.reduceMotion else { return bolt = .shown }
                // The battery comes to rest first.
                try? await Task.sleep(for: .seconds(0.42))
                guard !Task.isCancelled else { return }
                withAnimation(.spring(duration: 0.4, bounce: 0.35)) { bolt = .shown }
            }
    }
}

/// Where the battery is while the island has a certain height.
nonisolated struct BatteryPlace {
    /// Room on the side of a camera housing is short.
    static func small(notch: NotchGeometry?) -> Double { notch == nil ? 25 : 19 }
    static let large = 40.0
    /// From the left end of the large island.
    static let inset = 16.0
    /// The contact sticks out of the case.
    static let outline = 1.1

    var width: Double
    /// Measured from the center of the island.
    var center: Double
    /// Measured from the upper edge of the island.
    var middle: Double
    /// For the words, from none to all.
    var room: Double

    init(at height: Double, notch: NotchGeometry?) {
        let start = IslandLayout.batteryAlone(notch: notch), end = IslandLayout.peek(notch: notch)
        // A little more than one while the outline swings, and the battery swings with it.
        let progress = max((height - start.height) / (end.height - start.height), 0)
        func between(_ start: Double, _ end: Double) -> Double { start + (end - start) * progress }
        width = between(Self.small(notch: notch), Self.large)
        // Beside a camera housing it starts on the left, where the symbol of the closed island is.
        center = between(notch.map { -($0.width + NotchGeometry.sideWidth) / 2 } ?? 0, Self.inset + Self.large * Self.outline / 2 - end.width / 2)
        middle = between(start.height / 2, (end.height + end.topInset) / 2)
        room = ((progress - 0.6) / 0.35).clamped(to: 0...1)
    }
}
