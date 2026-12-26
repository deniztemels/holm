/// One movement of a key, without saying which key it was. Only where it sits and how it sounds.
public struct KeyStroke: Equatable, Sendable {
    public enum Shape: Int, CaseIterable, Sendable {
        case letter
        /// Return, Shift and the other wide ones.
        case wide
        case space
        case mouse
    }

    public var shape: Shape
    /// From the left edge of the keyboard, -1, to the right one, 1.
    public var place: Double
    public var isDown: Bool
    /// The end of a line.
    public var isReturn = false

    public init(shape: Shape, place: Double = 0, isDown: Bool, isReturn: Bool = false) {
        self.shape = shape
        self.place = place
        self.isDown = isDown
        self.isReturn = isReturn
    }
}

/// Turns the codes of keys into strokes. Remembers a code only for as long as its key is held.
public struct KeyBoard: Sendable {
    private var held: Set<Int> = []

    public init() {}

    /// A held key repeats itself, but it was pressed only once.
    public mutating func press(_ code: Int) -> KeyStroke? {
        held.insert(code).inserted ? Self.stroke(code, isDown: true) : nil
    }

    public mutating func release(_ code: Int) -> KeyStroke? {
        held.remove(code) == nil ? nil : Self.stroke(code, isDown: false)
    }

    /// Shift and its friends only say that something changed. Caps Lock says it once for every press.
    public mutating func change(_ code: Int) -> KeyStroke? {
        if code == Self.capsLock { return Self.stroke(code, isDown: true) }
        return held.contains(code) ? release(code) : press(code)
    }

    /// Some movements were missed, so nothing is known about the keys anymore.
    public mutating func forget() { held = [] }

    private static let capsLock = 57
    private static let space = 49
    private static let enter: Set = [36, 76]
    private static let wide: Set = [36, 76, 51, 48, 57, 56, 60, 55, 54]
    private static let numberPad: Set = [65, 67, 69, 71, 75, 76, 78, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92]

    /// The rows as they lie on the table. The codes belong to places, so another language changes nothing.
    private static let rows = [
        [53, 122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111],
        [10, 18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 27, 24, 51],
        [48, 12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 33, 30, 42],
        [57, 0, 1, 2, 3, 5, 4, 38, 40, 37, 41, 39, 36],
        [56, 50, 6, 7, 8, 9, 11, 45, 46, 43, 47, 44, 60],
        [63, 59, 58, 55, 49, 54, 61, 123, 125, 124]
    ]

    private static let places: [Int: Double] = {
        var places = [126: 0.78, space: -0.05]
        for row in rows {
            for (index, code) in row.enumerated() where places[code] == nil { places[code] = Double(index) / Double(row.count - 1) * 2 - 1 }
        }
        for code in numberPad { places[code] = 1 }
        return places
    }()

    static func stroke(_ code: Int, isDown: Bool) -> KeyStroke {
        KeyStroke(
            shape: code == space ? .space : wide.contains(code) ? .wide : .letter, place: places[code] ?? 0, isDown: isDown, isReturn: enter.contains(code)
        )
    }
}
