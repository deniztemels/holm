import SwiftUI

/// Translucent fill for controls on the glass. Follows light, dark and increased contrast.
struct ControlFill: ShapeStyle {
    enum Level: Double {
        case clear = 0
        case row = 0.07
        case control = 0.12
        case hovered = 0.2
        case strong = 0.85
    }

    var level: Level

    func resolve(in environment: EnvironmentValues) -> some ShapeStyle {
        let boost = environment.colorSchemeContrast == .increased ? 1.8 : 1
        return Color.primary.opacity(min(level.rawValue * boost, 1))
    }
}

extension ShapeStyle where Self == ControlFill {
    static func controlFill(_ level: ControlFill.Level) -> ControlFill { ControlFill(level: level) }
}
