import IslandCore
import SwiftUI

struct LevelSlider: View {
    static let height = 40.0

    var title: String
    var symbol: String
    @Binding var value: Double
    @State private var width = 1.0
    @State private var isDragging = false
    @FocusState private var isFocused: Bool
    @Environment(\.isEnabled) private var isEnabled

    private var geometry: LevelGeometry { LevelGeometry(length: width, thickness: Self.height) }

    var body: some View {
        Capsule()
            .fill(.controlFill(.control))
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(.controlFill(isEnabled ? .strong : .hovered))
                    .frame(width: geometry.fillLength(for: isEnabled ? value : 0))
            }
            .overlay(alignment: .leading) {
                Image(systemName: symbol, variableValue: value)
                    .foregroundStyle(isEnabled ? AnyShapeStyle(.background) : AnyShapeStyle(Color.islandSecondary))
                    .font(.islandBody)
                    .frame(width: Self.height)
            }
            .frame(height: Self.height)
            .scaleEffect(y: isDragging ? 1.08 : 1)
            .contentShape(.capsule)
            .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag(to: $0.location.x) }
                    .onEnded { _ in withAnimation(IslandMotion.control) { isDragging = false } }
            )
            .overlay {
                ScrollWheelReader { points in step(by: points / max(width, 1)) }
            }
            .overlay { FocusRing(outline: Capsule(), isFocused: isFocused) }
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
