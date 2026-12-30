import IslandCore
import SwiftUI

/// A battery as wide as it is told, filled as far as it is charged.
struct BatteryGlyph: View {
    var level: Double
    var color: Color
    var width: Double
    /// Only for one that charges.
    var bolt: BatteryBolt?

    var body: some View {
        let height = width * 0.5, radius = height * 0.34
        HStack(spacing: width * 0.04) {
            RoundedRectangle(cornerRadius: radius)
                .fill(color.opacity(0.35))
                .overlay(alignment: .leading) {
                    // A few percent must still be seen.
                    Rectangle()
                        .fill(color)
                        .frame(width: level <= 0 ? 0 : max(width * level.clamped(to: 0...1), width * 0.12))
                }
                .clipShape(.rect(cornerRadius: radius))
                .frame(width: width, height: height)
            // Only the outer half of a dot, like the contact of a real one.
            UnevenRoundedRectangle(bottomTrailingRadius: width * 0.06, topTrailingRadius: width * 0.06)
                .fill(color.opacity(0.35))
                .frame(width: width * 0.06, height: height * 0.36)
        }
        .modifier(WithBolt(bolt: bolt, width: width))
        .accessibilityHidden(true)
    }
}

/// The bolt strikes once, some time after the battery came.
enum BatteryBolt {
    case waiting, shown
}

private struct WithBolt: ViewModifier {
    var bolt: BatteryBolt?
    var width: Double

    func body(content: Content) -> some View {
        if let bolt {
            content
                // Keeps its distance from the charge, like the one of an iPhone.
                .overlay(alignment: .leading) { picture(bolt, margin: 0.103).blendMode(.destinationOut) }
                .compositingGroup()
                .overlay(alignment: .leading) { picture(bolt, margin: 0) }
        } else {
            content
        }
    }

    private func picture(_ bolt: BatteryBolt, margin: Double) -> some View {
        let height = width * 0.483, isShown = bolt == .shown
        return BoltShape()
            .fill(.white)
            .stroke(.white, style: StrokeStyle(lineWidth: height * (BoltShape.rounding + margin) * 2, lineJoin: .round))
            .frame(width: height * BoltShape.proportion, height: height)
            .scaleEffect(isShown ? 1 : 0.3)
            .opacity(isShown ? 1 : 0)
            // In the middle of the case, without the contact.
            .frame(width: width)
    }
}

/// Only the lines inside of a bolt. A round stroke around them makes its soft corners.
private struct BoltShape: Shape {
    static let proportion = 0.646
    /// Half of that stroke, measured by the height.
    static let rounding = 0.042

    func path(in rect: CGRect) -> Path {
        // One half. The other one is the same, turned around the middle.
        let half = [CGPoint(x: 0.703, y: 0.043), CGPoint(x: 0.47, y: 0.449), CGPoint(x: 0.934, y: 0.449)]
        let points = half + half.map { CGPoint(x: 1 - $0.x, y: 1 - $0.y) }
        var path = Path()
        path.addLines(points.map { CGPoint(x: rect.minX + $0.x * rect.width, y: rect.minY + $0.y * rect.height) })
        path.closeSubpath()
        return path
    }
}

/// How full something is, as a number and a battery of the same height. The number stands still, and the charge flows in once.
struct BatteryCharge: View {
    var level: Double
    var color: Color
    @State private var shown = 0.0

    var body: some View {
        HStack(spacing: 6) {
            Text(level, format: .percent.precision(.fractionLength(0)))
                .font(.islandCharge)
                .monospacedDigit()
                .foregroundStyle(color)
            BatteryGlyph(level: shown, color: color, width: 25)
        }
        .task {
            guard !IslandMotion.reduceMotion else { return shown = level }
            withAnimation(.smooth(duration: 1.1).delay(0.2)) { shown = level }
        }
        .onChange(of: level) { withAnimation(IslandMotion.contentIn) { shown = level } }
    }
}
