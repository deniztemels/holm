import IslandCore
import SwiftUI

/// Comes when somebody was brought back: where they are, for how long, and the way out.
struct StayPeek: View {
    var activity: Activity
    var model: IslandModel

    var body: some View {
        let timer = model.timer.timer
        TimelineView(CountdownSchedule(deadline: timer?.end ?? .distantPast, step: 60)) { context in
            let remaining = timer?.remaining(at: context.date) ?? 0
            StayLeaving(
                title: activity.title, detail: "\(Int((remaining / 60).rounded(.up))) min left",
                left: remaining / max(timer?.duration ?? 1, 1), leave: model.leaveStay
            )
        }
    }
}

/// The way out is a button that has to be held, so nobody leaves without wanting it.
struct StayLeaving: View {
    static let holdDuration = 3.0

    var title: String
    var detail: String
    var left = 1.0
    var leave: () -> Void
    @State private var isHeld = false
    @State private var isOver = false
    @State private var end = Schedule()

    var body: some View {
        HStack(spacing: 12) {
            StayRing(left: left, isHeld: isHeld || isOver, isOpen: isOver)
            TextPair(title: title, detail: detail)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            HoldButton(title: "Hold to leave", isHeld: $isHeld, leave: finish)
        }
        .onChange(of: isHeld) {
            guard !isOver else { return }
            guard isHeld else { return end.cancel() }
            end.once(after: Self.holdDuration, finish)
        }
        .onDisappear { if !isOver { end.cancel() } }
    }

    private func finish() {
        guard !isOver else { return }
        isOver = true
        Haptics.turn()
        // The lock is seen open before all of this goes away.
        end.once(after: 0.5, leave)
    }
}

/// The time that is left around a small lock. It runs empty under a held button and fills again when that is let go.
struct StayRing: View {
    var left: Double
    var isHeld = false
    var isOpen = false

    var body: some View {
        Circle()
            .stroke(Color.islandStay.opacity(0.25), lineWidth: 3)
            .overlay {
                Circle()
                    .trim(from: 0, to: isHeld ? 0 : left.clamped(to: 0...1))
                    .stroke(Color.islandStay, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(isHeld ? .linear(duration: StayLeaving.holdDuration) : .smooth(duration: 0.35), value: isHeld)
            }
            .frame(width: 33, height: 33)
            .overlay {
                Image(systemName: isOpen ? "lock.open.fill" : "lock.fill")
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.islandStay)
                    .contentTransition(IslandMotion.reduceMotion ? .identity : .symbolEffect(.replace.magic(fallback: .replace)))
                    .animation(IslandMotion.control, value: isOpen)
            }
            .frame(width: 40, height: 40)
            .accessibilityHidden(true)
    }
}

/// A click alone does nothing. Whoever cannot hold a button leaves with the action of VoiceOver.
private struct HoldButton: View {
    var title: String
    @Binding var isHeld: Bool
    var leave: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button {} label: {
            Text(title)
                .fixedSize()
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(.white.opacity(isHovered ? 0.24 : 0.16), in: .capsule)
        }
        .buttonStyle(HoldStyle(isHeld: $isHeld))
        .onHover { isHovered = $0 }
        .help("Hold for three seconds")
        .accessibilityHint("Lets you change to other apps again")
        .accessibilityAction { leave() }
    }
}

private struct HoldStyle: ButtonStyle {
    @Binding var isHeld: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(configuration.isPressed ? IslandMotion.press : IslandMotion.release, value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { isHeld = configuration.isPressed }
    }
}
