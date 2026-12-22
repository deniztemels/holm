import SwiftUI

struct WaveformShape: Shape {
    var phase: Double
    var isActive: Bool

    private static let speeds = [5.1, 7.3, 4.4, 6.2, 5.7]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let count = Self.speeds.count
        let barWidth = rect.width / Double(count * 2 - 1)
        for (index, speed) in Self.speeds.enumerated() {
            let wave = (sin(phase * speed + Double(index) * 1.7) + 1) / 2
            let height = isActive ? rect.height * (0.25 + 0.75 * wave) : barWidth
            let bar = CGRect(
                x: rect.minX + Double(index * 2) * barWidth,
                y: rect.midY - height / 2,
                width: barWidth,
                height: height
            )
            path.addRoundedRect(in: bar, cornerSize: CGSize(width: barWidth / 2, height: barWidth / 2))
        }
        return path
    }
}
