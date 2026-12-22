import IslandCore
import SwiftUI

/// A slim bar between a quiet and a loud symbol. It gets thicker under the pointer.
struct LevelSlider: View {
    private static let thickness = 7.0

    var title: String
    var low: String
    var high: String
    @Binding var value: Double
    @State private var width = 1.0
    @State private var isDragging = false
    @State private var isHovered = false
    @FocusState private var isFocused: Bool
    @Environment(\.isEnabled) private var isEnabled

    private var thickness: Double { isDragging || isHovered ? 11 : Self.thickness }
    private var geometry: LevelGeometry { LevelGeometry(length: width, thickness: Self.thickness) }

    var body: some View {
        HStack(spacing: 10) {
            symbol(low, isLit: value == 0)
            bar
            symbol(high, isLit: value > 0.66)
        }
        .focusable(isEnabled, interactions: .edit)
        .focused($isFocused)
        .focusEffectDisabled()
        // Up and down keep moving between the controls.
        .onKeyPress(keys: [.leftArrow]) { _ in step(by: -0.05) }
        .onKeyPress(keys: [.rightArrow]) { _ in step(by: 0.05) }
        .accessibilityRepresentation {
            Slider(value: $value) { Text(title) }
        }
    }

    private func symbol(_ name: String, isLit: Bool) -> some View {
        Image(systemName: name)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(isLit ? Color.white : Color.islandSecondary)
            .frame(width: 20)
    }

    private var bar: some View {
        Capsule()
            .fill(.white.opacity(0.18))
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(.white)
                    .frame(width: geometry.fillLength(for: value))
                    // Keys and the volume keys of the keyboard. Under the pointer the bar follows by itself.
                    .transaction(value: value) { if !isDragging { $0.animation = .smooth(duration: 0.2) } }
            }
            .frame(height: thickness)
            .overlay { FocusRing(outline: Capsule(), isFocused: isFocused) }
            // Easier to hit than to see.
            .frame(height: 24)
            .contentShape(.rect)
            .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
            .onHover { hovering in withAnimation(IslandMotion.control) { isHovered = hovering } }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag(to: $0.location.x) }
                    .onEnded { _ in withAnimation(IslandMotion.control) { isDragging = false } }
            )
            .overlay {
                ScrollWheelReader { points in step(by: points / max(width, 1)) }
            }
    }

    /// Only the press is animated. After that the fill sticks to the pointer.
    private func drag(to position: Double) {
        let target = geometry.value(at: position)
        if isDragging, LevelNotch.isCrossed(from: value, to: target) { Haptics.step() }
        if isDragging {
            value = target
        } else {
            withAnimation(IslandMotion.control) {
                isDragging = true
                value = target
            }
        }
    }

    @discardableResult
    private func step(by amount: Double) -> KeyPress.Result {
        guard isEnabled else { return .ignored }
        value = LevelGeometry.clamp(value + amount)
        return .handled
    }
}
