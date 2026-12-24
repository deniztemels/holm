/// The keys for volume and brightness as macOS sends them, and what they do to a level.
public enum LevelKey: Equatable, Sendable {
    case volumeUp, volumeDown, mute, brightnessUp, brightnessDown

    public struct Press: Equatable, Sendable {
        public var key: LevelKey
        /// False when the key comes up again.
        public var isDown: Bool
    }

    public var isBrightness: Bool { self == .brightnessUp || self == .brightnessDown }
    public var goesUp: Bool { self == .volumeUp || self == .brightnessUp }

    /// Reads `data1` of a system event about special keys. Returns nothing for every other key, such as play.
    public static func press(subtype: Int, data: Int) -> Press? {
        guard subtype == 8 else { return nil }
        let key: LevelKey
        switch (data >> 16) & 0xFFFF {
        case 0: key = .volumeUp
        case 1: key = .volumeDown
        case 2: key = .brightnessUp
        case 3: key = .brightnessDown
        case 7: key = .mute
        default: return nil
        }
        switch (data >> 8) & 0xFF {
        case 0x0A: return Press(key: key, isDown: true)
        case 0x0B: return Press(key: key, isDown: false)
        default: return nil
        }
    }

    /// Sixteen steps like macOS, or 64 with Shift and Option. A level between two steps goes to the next one.
    public static func step(from level: Double, up: Bool, isFine: Bool) -> Double {
        let steps = isFine ? 64.0 : 16
        // The hardware rounds, so a level can lie a hair beside its step.
        let position = LevelGeometry.clamp(level) * steps
        let next = up ? (position + 0.05).rounded(.down) + 1 : (position - 0.05).rounded(.up) - 1
        return LevelGeometry.clamp(next / steps)
    }
}
