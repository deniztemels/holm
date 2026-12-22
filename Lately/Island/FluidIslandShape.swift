import SwiftUI

/// Outline that grows out of the top edge. A top wider than the body reads as a flare,
/// a narrower one as the neck of a hanging drop.
nonisolated struct FluidIslandShape: Shape {
    var width: Double
    var topWidth: Double
    var height: Double
    var cornerRadius: Double
    /// Extra curve on the bottom edge while the island is moving.
    var sag: Double

    func path(in rect: CGRect) -> Path {
        let center = rect.midX
        let top = rect.minY
        let bottom = top + height
        let halfBody = width / 2
        let halfTop = topWidth / 2
        let radius = min(cornerRadius, halfBody, height * 0.5)
        let difference = halfBody - halfTop
        let isNeck = difference > 0
        let depth = min(isNeck ? difference * 1.1 : -difference * 1.15, max(height - radius, 0))
        let curve = radius * 0.4

        func point(_ side: Double, _ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: center + side * x, y: y)
        }
        // Control points for the edge between the screen and the body.
        let upper = isNeck ? (halfTop, top + depth * 0.62) : (halfBody + 0.1 * -difference, top)
        let lower = isNeck ? (halfBody, top + depth * 0.3) : (halfBody, top + depth * 0.1)

        var path = Path()
        path.move(to: point(-1, halfTop, top))
        path.addCurve(
            to: point(-1, halfBody, top + depth),
            control1: point(-1, upper.0, upper.1),
            control2: point(-1, lower.0, lower.1)
        )
        path.addLine(to: point(-1, halfBody, bottom - radius))
        path.addCurve(
            to: point(-1, halfBody - radius, bottom),
            control1: point(-1, halfBody, bottom - curve),
            control2: point(-1, halfBody - curve, bottom)
        )
        path.addCurve(
            to: point(1, halfBody - radius, bottom),
            control1: point(-1, (halfBody - radius) * 0.45, bottom + sag * 1.33),
            control2: point(1, (halfBody - radius) * 0.45, bottom + sag * 1.33)
        )
        path.addCurve(
            to: point(1, halfBody, bottom - radius),
            control1: point(1, halfBody - curve, bottom),
            control2: point(1, halfBody, bottom - curve)
        )
        path.addLine(to: point(1, halfBody, top + depth))
        path.addCurve(
            to: point(1, halfTop, top),
            control1: point(1, lower.0, lower.1),
            control2: point(1, upper.0, upper.1)
        )
        path.closeSubpath()
        return path
    }
}
