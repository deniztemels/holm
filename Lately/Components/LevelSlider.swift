import SwiftUI

struct LevelSlider: View {
    var title: String
    var symbol: String
    @Binding var value: Double
    @State private var width = 1.0
    @State private var isDragging = false

    var body: some View {
        Capsule()
            .fill(.white.opacity(0.16))
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(.white.opacity(0.92))
                    .frame(width: max(34, width * value))
            }
            .overlay(alignment: .leading) {
                Image(systemName: symbol, variableValue: value)
                    .foregroundStyle(.black.opacity(0.7))
                    .font(.islandBody)
                    .frame(width: 34)
            }
            .clipShape(.capsule)
            .frame(height: 32)
            .scaleEffect(y: isDragging ? 1.08 : 1)
            .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { update(to: $0.location.x) }
                    .onEnded { _ in withAnimation(IslandMotion.control) { isDragging = false } }
            )
            .accessibilityRepresentation {
                Slider(value: $value) { Text(title) }
            }
    }

    private func update(to position: Double) {
        withAnimation(IslandMotion.control) {
            isDragging = true
            value = min(max(position / max(width, 1), 0), 1)
        }
    }
}
