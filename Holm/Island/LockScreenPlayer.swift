import AppKit
import SwiftUI

/// Shows the song while the Mac is locked, in a window of its own. The island stays where it is.
final class LockScreenPlayer {
    private static let size = CGSize(width: 380, height: 150)
    /// Between the clock and the picture of the user, as a part of the height.
    private static let place = 0.3

    private let model: IslandModel
    private var window: NSPanel?

    init(model: IslandModel) {
        self.model = model
    }

    #if DEBUG
    var shownWindow: NSPanel? { window }
    #endif

    func lockChanged(_ isLocked: Bool) {
        isLocked && model.preferences.showsLockScreenPlayer && model.music.state != nil ? show() : hide()
    }

    private func show() {
        hide()
        guard let space = LockScreenSpace.shared, let screen = IslandScreens.screen(for: model.preferences.screen) else { return }
        let window = QuietPanel(
            contentRect: CGRect(
                x: screen.frame.midX - Self.size.width / 2, y: screen.frame.minY + screen.frame.height * Self.place,
                width: Self.size.width, height: Self.size.height
            ),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
        )
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.hidesOnDeactivate = false
        window.animationBehavior = .none
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: LockScreenCard(music: model.music).frame(width: Self.size.width, height: Self.size.height))
        window.orderFrontRegardless()
        self.window = window
        // Below the lock screen it would only come out on the desktop afterwards.
        if !space.add(window) { hide() }
    }

    private func hide() {
        window?.close()
        window = nil
    }
}

/// Never takes the keyboard, because somebody types a password there.
private final class QuietPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
