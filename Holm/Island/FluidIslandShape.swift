import SwiftUI

/// Outline of the island. Closed, it grows out of the top edge of the screen with two small flares.
/// Open, it floats below the edge with four round corners.
nonisolated struct FluidIslandShape: Shape {
    var width: Double
    var height: Double
    /// Distance from the top edge of the screen.
    var gap: Double
    /// Radius of the upper corners. Below zero they turn outward and become flares.
    var topRadius: Double
    var cornerRadius: Double
    /// How far the second activity has separated, from zero to one.
    var split = 0.0
    var bubbleCenter = 0.0
    var bubbleWidth = 0.0

    func path(in rect: CGRect) -> Path {
        let island = outline(center: rect.midX, width: width, top: rect.minY + gap, height: height)
        guard split > 0.01 else { return island }
        // As tall as the island at any moment. Lower than that it hung on the side of a growing island and cut the cover.
        let bubble = outline(center: rect.midX + bubbleCenter, width: bubbleWidth, top: rect.minY + gap, height: height)
        return island.union(bubble)
    }

    private func outline(center: Double, width: Double, top: Double, height: Double) -> Path {
        let half = width / 2
        let left = center - half
        let right = center + half
        let bottom = top + height
        let limit = min(half, height / 2)
        let lower = Corner(radius: cornerRadius, limit: limit)

        var path = Path()
        if topRadius >= 0 {
            let upper = Corner(radius: topRadius, limit: limit)
            path.move(to: CGPoint(x: left, y: top + upper.extent))
            path.addCurve(
                to: CGPoint(x: left + upper.extent, y: top),
                control1: CGPoint(x: left, y: top + upper.control), control2: CGPoint(x: left + upper.control, y: top)
            )
            path.addLine(to: CGPoint(x: right - upper.extent, y: top))
            path.addCurve(
                to: CGPoint(x: right, y: top + upper.extent),
                control1: CGPoint(x: right - upper.control, y: top), control2: CGPoint(x: right, y: top + upper.control)
            )
        } else {
            let flare = min(-topRadius, limit)
            path.move(to: CGPoint(x: left, y: top + flare))
            path.addQuadCurve(to: CGPoint(x: left - flare, y: top), control: CGPoint(x: left, y: top))
            path.addLine(to: CGPoint(x: right + flare, y: top))
            path.addQuadCurve(to: CGPoint(x: right, y: top + flare), control: CGPoint(x: right, y: top))
        }
        path.addLine(to: CGPoint(x: right, y: bottom - lower.extent))
        path.addCurve(
            to: CGPoint(x: right - lower.extent, y: bottom),
            control1: CGPoint(x: right, y: bottom - lower.control), control2: CGPoint(x: right - lower.control, y: bottom)
        )
        path.addLine(to: CGPoint(x: left + lower.extent, y: bottom))
        path.addCurve(
            to: CGPoint(x: left, y: bottom - lower.extent),
            control1: CGPoint(x: left + lower.control, y: bottom), control2: CGPoint(x: left, y: bottom - lower.control)
        )
        path.closeSubpath()
        return path
    }

    /// Eases into the straight edge earlier than a circle does, like the corners of Apple's own devices.
    /// Without room for that it becomes a plain circle, so a low island ends as a capsule.
    private struct Corner {
        var extent: Double
        var control: Double

        init(radius: Double, limit: Double) {
            let radius = min(radius, limit)
            extent = min(radius * 1.28, limit)
            // Puts the middle of the curve where the circle has it.
            control = max((radius * 2.343 - extent) / 3, 0)
        }
    }
}
