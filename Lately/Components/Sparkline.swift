import IslandCore
import SwiftUI

/// The last few values as one soft line.
struct Sparkline: View {
    /// Between zero and one, oldest first.
    var values: [Double]
    var color: Color

    var body: some View {
        GeometryReader { geometry in
            let line = path(in: geometry.size)
            line
                .stroke(color, style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round))
                .background {
                    var area = line
                    let _ = close(&area, in: geometry.size)
                    area.fill(LinearGradient(colors: [color.opacity(0.35), color.opacity(0)], startPoint: .top, endPoint: .bottom))
                }
        }
        .accessibilityHidden(true)
    }

    private func path(in size: CGSize) -> Path {
        guard values.count > 1 else { return Path() }
        let points = values.enumerated().map { index, value in
            CGPoint(x: size.width * Double(index) / Double(values.count - 1), y: size.height * (1 - value.clamped(to: 0...1)))
        }
        var path = Path()
        path.move(to: points[0])
        for (from, to) in zip(points, points.dropFirst()) {
            let middle = (from.x + to.x) / 2
            path.addCurve(to: to, control1: CGPoint(x: middle, y: from.y), control2: CGPoint(x: middle, y: to.y))
        }
        return path
    }

    private func close(_ path: inout Path, in size: CGSize) {
        guard values.count > 1 else { return }
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.addLine(to: CGPoint(x: 0, y: size.height))
        path.closeSubpath()
    }
}
