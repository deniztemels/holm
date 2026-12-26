import Foundation

/// A keyboard that exists only as numbers. Every sound is made from a short click, a few ringing tones and a little noise,
/// as in a real key: the switch gives way, the key hits the bottom and the case answers.
public enum KeyVoice: String, CaseIterable, Codable, Sendable {
    case walnut
    case felt
    case pebble
    case brass

    public var name: String { rawValue.capitalized }

    /// In one word, for the settings.
    public var character: String {
        switch self {
        case .walnut: "deep"
        case .felt: "quiet"
        case .pebble: "bright"
        case .brass: "clicky"
        }
    }

    public static let rate = 48_000.0
    /// No two strokes of a real key are the same.
    public static let variations = 5

    struct Tone { var frequency, decay, gain: Double }

    struct Recipe {
        /// The first touch: how high, how long and how loud.
        var click: Tone
        /// What rings when the key hits the bottom.
        var body: [Tone]
        /// The dull part of the impact.
        var thud: Tone
        /// A switch that snaps says so before the key arrives.
        var snap = 0.0
        /// When the key arrives, in seconds.
        var travel: Double
    }

    var recipe: Recipe {
        switch self {
        case .walnut:
            Recipe(
                click: Tone(frequency: 2100, decay: 0.0016, gain: 0.22),
                body: [Tone(frequency: 210, decay: 0.021, gain: 0.8), Tone(frequency: 415, decay: 0.017, gain: 0.55), Tone(frequency: 930, decay: 0.008, gain: 0.22)],
                thud: Tone(frequency: 650, decay: 0.009, gain: 0.55), travel: 0.004
            )
        case .felt:
            Recipe(
                click: Tone(frequency: 1300, decay: 0.0014, gain: 0.08),
                body: [Tone(frequency: 165, decay: 0.016, gain: 0.7), Tone(frequency: 320, decay: 0.011, gain: 0.35)],
                thud: Tone(frequency: 420, decay: 0.008, gain: 0.6), travel: 0.004
            )
        case .pebble:
            Recipe(
                click: Tone(frequency: 3900, decay: 0.0018, gain: 0.35),
                body: [Tone(frequency: 480, decay: 0.014, gain: 0.45), Tone(frequency: 1240, decay: 0.012, gain: 0.5), Tone(frequency: 2350, decay: 0.007, gain: 0.3)],
                thud: Tone(frequency: 1500, decay: 0.006, gain: 0.4), travel: 0.003
            )
        case .brass:
            Recipe(
                click: Tone(frequency: 4600, decay: 0.0022, gain: 0.5),
                body: [Tone(frequency: 330, decay: 0.016, gain: 0.45), Tone(frequency: 1650, decay: 0.009, gain: 0.35), Tone(frequency: 3300, decay: 0.008, gain: 0.25)],
                thud: Tone(frequency: 1100, decay: 0.007, gain: 0.4), snap: 0.7, travel: 0.009
            )
        }
    }

    /// The sound of one stroke, between -1 and 1. The same variation always sounds the same.
    public func samples(_ shape: KeyStroke.Shape, isDown: Bool, variation: Int) -> [Float] {
        var chance = Chance(seed: UInt64(variation + 1) &* 7919 &+ UInt64(shape.rawValue) &* 104_729 &+ (isDown ? 0 : 1_299_709) &+ UInt64(name.utf8.reduce(0) { $0 * 31 + Int($1) }))
        let recipe = recipe
        // Wide keys are heavier, and a mouse button is small and light.
        let (pitch, length, loudness): (Double, Double, Double) = switch shape {
        case .letter: (1, 1, 1)
        case .wide: (0.84, 1.2, 1.05)
        case .space: (0.68, 1.5, 1.12)
        case .mouse: (2.1, 0.45, 0.5)
        }
        // On its way up a key only meets the top of the switch, which is smaller than the case.
        let direction = isDown ? (pitch: 1.0, length: 1.0, loudness: 1.0) : (pitch: 1.55, length: 0.6, loudness: 0.42)
        let tune = pitch * direction.pitch * (1 + chance.next(within: 0.045))
        let ring = length * direction.length
        let travel = isDown && shape != .mouse ? recipe.travel * (1 + chance.next(within: 0.2)) : 0.001

        var sound = [Double](repeating: 0, count: Int((0.09 + 0.09 * length) * Self.rate))
        add(noise: recipe.click, at: 0.0004, to: &sound, pitch: direction.pitch, length: 1, &chance)
        if recipe.snap > 0, isDown {
            add(noise: Tone(frequency: 5200, decay: 0.0012, gain: recipe.snap), at: travel * 0.35, to: &sound, pitch: 1, length: 1, &chance)
        }
        for tone in recipe.body {
            let start = Int(travel * Self.rate), frequency = tone.frequency * tune * (1 + chance.next(within: 0.02))
            let gain = tone.gain * (1 + chance.next(within: 0.15))
            for index in start..<sound.count {
                let time = Double(index - start) / Self.rate
                sound[index] += gain * exp(-time / (tone.decay * ring)) * sin(2 * .pi * frequency * time)
            }
        }
        add(noise: recipe.thud, at: travel, to: &sound, pitch: tune, length: ring, &chance)
        // The wire below a space bar follows a moment later.
        if shape == .space { add(noise: Tone(frequency: 2600, decay: 0.002, gain: 0.12), at: travel + 0.009, to: &sound, pitch: 1, length: 1, &chance) }
        return finish(sound, peak: 0.62 * loudness * direction.loudness * (1 + chance.next(within: 0.1)))
    }

    /// A small bell for the end of a line, as on a typewriter.
    public static let bell: [Float] = {
        let tones = [Tone(frequency: 2093, decay: 0.28, gain: 0.6), Tone(frequency: 4210, decay: 0.16, gain: 0.25), Tone(frequency: 5650, decay: 0.09, gain: 0.12)]
        let sound = (0..<Int(0.9 * rate)).map { index in
            let time = Double(index) / rate
            return tones.reduce(0) { $0 + $1.gain * exp(-time / $1.decay) * sin(2 * .pi * $1.frequency * time) }
        }
        return KeyVoice.walnut.finish(sound, peak: 0.3)
    }()

    /// Noise around one frequency that dies away.
    private func add(noise tone: Tone, at start: Double, to sound: inout [Double], pitch: Double, length: Double, _ chance: inout Chance) {
        let angle = 2 * Double.pi * min(tone.frequency * pitch, Self.rate * 0.4) / Self.rate, alpha = sin(angle) / 1.4
        var (x1, x2, y1, y2) = (0.0, 0.0, 0.0, 0.0)
        for index in Int(start * Self.rate)..<sound.count {
            let time = Double(index) / Self.rate - start
            let x = chance.next(within: 1) * exp(-time / (tone.decay * length))
            let y = (alpha * (x - x2) + 2 * cos(angle) * y1 - (1 - alpha) * y2) / (1 + alpha)
            (x2, x1, y2, y1) = (x1, x, y1, y)
            sound[index] += y * tone.gain * 2.4
        }
    }

    /// No jump at the beginning and none at the end, because a jump is a crack.
    private func finish(_ sound: [Double], peak: Double) -> [Float] {
        let loudest = max(sound.reduce(0) { max($0, abs($1)) }, 1e-9), last = sound.count - 1
        let rise = 0.0003 * Self.rate, fall = 0.012 * Self.rate
        return sound.enumerated().map { index, value in
            Float(value / loudest * peak * min(Double(index) / rise, 1) * min(Double(last - index) / fall, 1))
        }
    }

    /// Chance that can be repeated.
    private struct Chance {
        private var state: UInt64
        init(seed: UInt64) { state = seed }

        /// Between -limit and limit.
        mutating func next(within limit: Double) -> Double {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return (Double((z ^ (z >> 31)) >> 11) / Double(1 << 53) * 2 - 1) * limit
        }
    }
}

/// What the user chose. A version that knows more or less than this one can still read it.
public struct KeySoundSettings: Codable, Equatable, Sendable {
    public var isOn = false
    public var voice = KeyVoice.walnut
    /// From zero to one, on top of the volume of the Mac.
    public var volume = 0.5
    public var ringsOnReturn = false
    public var clicksWithMouse = false
    /// The others in a call should not hear it.
    public var restsInCalls = true

    public init() {}

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func value<Value: Decodable>(_ key: CodingKeys, or standard: Value) -> Value { (try? values.decodeIfPresent(Value.self, forKey: key)) ?? standard }
        isOn = value(.isOn, or: isOn)
        voice = value(.voice, or: voice)
        volume = min(max(value(.volume, or: volume), 0), 1)
        ringsOnReturn = value(.ringsOnReturn, or: ringsOnReturn)
        clicksWithMouse = value(.clicksWithMouse, or: clicksWithMouse)
        restsInCalls = value(.restsInCalls, or: restsInCalls)
    }
}
