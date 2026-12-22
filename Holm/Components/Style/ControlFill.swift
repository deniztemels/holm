import SwiftUI

/// Translucent fill for controls on the glass. Dark enough to carry a white label over a white window,
/// and on the black part of the island as light as its level says.
struct ControlFill: ShapeStyle {
    enum Level: Double {
        case clear = 0
        case row = 0.07
        case control = 0.12
        case hovered = 0.2
        case strong = 0.85
    }

    private static let cover = 0.6

    var level: Level

    func resolve(in environment: EnvironmentValues) -> some ShapeStyle {
        let boost = environment.colorSchemeContrast == .increased ? 1.8 : 1
        let light = min(level.rawValue * boost, 1)
        guard light > 0 else { return Color.clear }
        let cover = max(light, Self.cover)
        return Color(white: light / cover).opacity(cover)
    }
}

extension ShapeStyle where Self == ControlFill {
    static func controlFill(_ level: ControlFill.Level) -> ControlFill { ControlFill(level: level) }
}
