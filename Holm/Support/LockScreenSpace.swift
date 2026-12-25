import AppKit

/// The one place of macOS that lies above the lock screen. Apps have no public way there, so this asks SkyLight, which draws all windows.
/// If a later macOS has none of these functions, there is no space and nothing is shown.
final class LockScreenSpace {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias Create = @convention(c) (Int32, Int32, Int32) -> Int32
    private typealias SetLevel = @convention(c) (Int32, Int32, Int32) -> Int32
    private typealias Show = @convention(c) (Int32, CFArray) -> Int32
    private typealias Move = @convention(c) (Int32, Int32, CFArray, Int32) -> Int32

    /// The lock screen itself is at 300.
    private static let level: Int32 = 400
    static let shared = LockScreenSpace()

    private let connection: Int32
    private let space: Int32
    private let move: Move

    private init?() {
        guard let library = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY),
              let main = dlsym(library, "SLSMainConnectionID"), let create = dlsym(library, "SLSSpaceCreate"),
              let setLevel = dlsym(library, "SLSSpaceSetAbsoluteLevel"), let show = dlsym(library, "SLSShowSpaces"),
              let move = dlsym(library, "SLSSpaceAddWindowsAndRemoveFromSpaces") else { return nil }
        connection = unsafeBitCast(main, to: MainConnection.self)()
        space = unsafeBitCast(create, to: Create.self)(connection, 1, 0)
        self.move = unsafeBitCast(move, to: Move.self)
        guard space != 0 else { return nil }
        _ = unsafeBitCast(setLevel, to: SetLevel.self)(connection, space, Self.level)
        _ = unsafeBitCast(show, to: Show.self)(connection, [space] as CFArray)
    }

    /// Returns whether macOS took it. The window has to be on the screen already.
    func add(_ window: NSWindow) -> Bool {
        move(connection, space, [window.windowNumber] as CFArray, 7) == 0
    }
}
