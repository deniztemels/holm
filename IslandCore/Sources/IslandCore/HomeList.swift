/// What the Now page is made of, in the order the user chose.
public struct HomeList: Equatable, Sendable {
    public enum Module: String, CaseIterable, Sendable {
        case music, timer, event, system, sound, shelf
    }

    public static let standard = HomeList([.music, .timer])

    public private(set) var shown: [Module]

    public init(_ modules: [Module]) {
        shown = modules.reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

    /// Reads what was saved. Names from a newer version are left out.
    public init(names: [String]) {
        self.init(names.compactMap(Module.init))
    }

    public var names: [String] { shown.map(\.rawValue) }

    /// What the page shows right now. A player that was called and a clock that runs are there even if nobody chose them,
    /// the clock below the player, so the buttons of the player stay where they are.
    public func modules(hasPlayer: Bool, hasClock: Bool) -> [Module] {
        var modules = shown.filter { $0 != .music || hasPlayer }
        if hasPlayer, !modules.contains(.music) { modules.insert(.music, at: 0) }
        if hasClock, !modules.contains(.timer) { modules.insert(.timer, at: (modules.firstIndex(of: .music) ?? -1) + 1) }
        return modules
    }

    public var hidden: [Module] { Module.allCases.filter { !shown.contains($0) } }

    public mutating func toggle(_ module: Module) {
        if let index = shown.firstIndex(of: module) {
            shown.remove(at: index)
        } else {
            shown.append(module)
        }
    }

    /// Positions outside the list lead to its ends.
    public mutating func move(_ module: Module, to position: Int) {
        guard let index = shown.firstIndex(of: module) else { return }
        shown.remove(at: index)
        shown.insert(module, at: position.clamped(to: 0...shown.count))
    }
}
