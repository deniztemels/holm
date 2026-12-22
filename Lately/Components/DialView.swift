import IslandCore
import SwiftUI

/// Turn the ring to set the minutes, like the timer of a kitchen.
struct DialView: View {
    private static let line = 13.0

    @Binding var minutes: Int
    var color: Color
    var size: Double
    @State private var dial = TimerDial(minutes: 1)
    @State private var isTurning = false
    @State private var isHovered = false
    @FocusState private var isFocused: Bool

    var body: some View {
        let part = Double(minutes) / 60
        ZStack {
            ticks
            Circle()
                .stroke(color.opacity(part > 1 ? 0.45 : 0.18), lineWidth: Self.line)
            Circle()
                .trim(from: 0, to: minutes % 60 == 0 ? 1 : part.truncatingRemainder(dividingBy: 1))
                .stroke(color, style: StrokeStyle(lineWidth: Self.line, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Circle()
                .fill(.white)
                .frame(width: Self.line + (isTurning || isHovered ? 9 : 5))
                .shadow(color: .black.opacity(0.5), radius: 3, y: 1)
                .offset(y: -(size - Self.line) / 2)
                .rotationEffect(.degrees(part * 360))
            VStack(spacing: -3) {
                Text("\(minutes)")
                    .font(.system(size: 38, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(minutes)))
                Text("min")
                    .font(.islandDetail)
                    .foregroundStyle(Color.islandSecondary)
            }
        }
        .padding(Self.line / 2)
        .frame(width: size, height: size)
        .contentShape(.circle)
        .animation(isTurning ? .snappy(duration: 0.12) : IslandMotion.control, value: minutes)
        .onHover { hovering in withAnimation(IslandMotion.control) { isHovered = hovering } }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { turn(to: $0.location) }
                .onEnded { _ in
                    isTurning = false
                    dial.release()
                }
        )
        .overlay { FocusRing(outline: Circle(), isFocused: isFocused) }
        .focusable(interactions: .edit)
        .focused($isFocused)
        .focusEffectDisabled()
        .onKeyPress(keys: [.leftArrow]) { _ in step(by: -5) }
        .onKeyPress(keys: [.rightArrow]) { _ in step(by: 5) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Minutes")
        .accessibilityValue("\(minutes)")
        .accessibilityAdjustableAction { direction in _ = step(by: direction == .increment ? 5 : -5) }
    }

    private var ticks: some View {
        ForEach(0..<12, id: \.self) { index in
            Capsule()
                .fill(.white.opacity(index % 3 == 0 ? 0.55 : 0.25))
                .frame(width: 2, height: index % 3 == 0 ? 7 : 4)
                .offset(y: -(size / 2 - Self.line * 1.9))
                .rotationEffect(.degrees(Double(index) * 30))
        }
    }

    private func turn(to point: CGPoint) {
        if !isTurning {
            isTurning = true
            dial = TimerDial(minutes: minutes)
        }
        let position = atan2(point.x - size / 2, size / 2 - point.y) / (2 * .pi)
        guard dial.turn(to: position < 0 ? position + 1 : position) else { return }
        // Every five minutes can be felt.
        if dial.minutes / 5 != minutes / 5 { Haptics.step() }
        minutes = dial.minutes
    }

    private func step(by amount: Int) -> KeyPress.Result {
        minutes = TimerDial(minutes: minutes + amount).minutes
        return .handled
    }
}
