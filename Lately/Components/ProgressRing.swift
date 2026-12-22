import SwiftUI

/// Fills up when it appears and then follows its value.
struct ProgressRing: View {
    var value: Double
    var color: Color
    var lineWidth: Double
    @State private var shown = 0.0

    var body: some View {
        Circle()
            .stroke(color.opacity(0.24), lineWidth: lineWidth)
            .overlay {
                Circle()
                    .trim(from: 0, to: shown)
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .padding(lineWidth / 2)
            .onAppear {
                withAnimation(IslandMotion.reduceMotion ? nil : .spring(duration: 0.9, bounce: 0.12)) { shown = clamped }
            }
            .onChange(of: clamped) { withAnimation(IslandMotion.control) { shown = clamped } }
            .accessibilityHidden(true)
    }

    private var clamped: Double { min(max(value, 0), 1) }
}
