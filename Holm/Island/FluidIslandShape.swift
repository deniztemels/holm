import IslandCore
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
    /// How far a pulled drop hangs below the island.
    var drop = 0.0

    func path(in rect: CGRect) -> Path {
        let island = outline(center: rect.midX, width: width, top: rect.minY + gap, height: height)
        let body = drop > 0.5 ? island.union(droplet(center: rect.midX, top: rect.minY + gap + height)) : island
        guard split > 0.01 else { return body }
        // As tall as the island at any moment. Lower than that it hung on the side of a growing island and cut the cover.
        let bubble = outline(center: rect.midX + bubbleCenter, width: bubbleWidth, top: rect.minY + gap, height: height)
        return body.union(bubble)
    }

    /// Wide and flat at first. The neck becomes thinner the further it is pulled, and the drop at its end rounder.
    private func droplet(center: Double, top: Double) -> Path {
        let tension = DropPull.tension(ofReach: drop)
        func between(_ start: Double, _ end: Double) -> Double { start + (end - start) * tension }
        let base = min(width / 2 - cornerRadius, between(70, 34))
        let radius = min(between(30, 12), base * 0.8), depth = min(drop / 2, between(10, 13))
        let middle = drop - depth
        // Past the center at the end, which is what draws the neck in.
        let pinch = between(base * 0.7, -15)
        // The handles of a circle.
        let round = radius * 0.552, deep = depth * 0.552
        let shoulder = middle - max(deep, middle * 0.42)
        func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: center + x, y: top + y) }

        var path = Path()
        // Begins inside of the island, so no seam shows.
        path.move(to: point(-base, -2))
        path.addLine(to: point(-base, 0))
        path.addCurve(to: point(-radius, middle), control1: point(-pinch, 0), control2: point(-radius, shoulder))
        path.addCurve(to: point(0, drop), control1: point(-radius, middle + deep), control2: point(-round, drop))
        path.addCurve(to: point(radius, middle), control1: point(round, drop), control2: point(radius, middle + deep))
        path.addCurve(to: point(base, 0), control1: point(radius, shoulder), control2: point(pinch, 0))
        path.addLine(to: point(base, -2))
        path.closeSubpath()
        return path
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
