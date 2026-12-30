import Foundation
import IslandCore

/// Staying in a few apps while a focus runs. Whoever changes to another one is brought back and can let go there.
extension IslandModel {
    func offerLeaving() {
        guard let stay = timer.stay else { return }
        insist(on: Activity(id: "stay", kind: .stay, title: stay.current.name), for: HoverMachine.screenshotDuration)
    }

    /// The clock goes on, only the other apps are free again.
    func leaveStay() {
        timer.leaveStay()
        if announced?.kind == .stay { close() }
    }

    func connectStay() {
        apps.onFront = { [weak self] in
            // An app comes forward twice when macOS changes to its desktop. Whoever answers the first time makes the screen jump back and forth.
            self?.settlingOfFront.once(after: 0.4) { self?.keepFront(isAttempt: true) }
        }
        apps.onQuit = { [weak self] id in
            guard let self, let stay = timer.stay, stay.apps.contains(where: { $0.id == id }) else { return }
            // Without any of them there is no place to stay.
            if !stay.apps.contains(where: { $0.id != id && self.apps.isOpen($0) }) { leaveStay() }
        }
    }

    /// Nobody tried to leave when a focus begins while another app is in front, so nothing is said about it then.
    func keepFront(isAttempt: Bool) {
        guard timer.holdsApp, let front = apps.front else { return }
        switch timer.answer(to: front) {
        case .nothing: break
        case .comeBack:
            guard let app = timer.stay?.order.first(where: apps.isOpen) else { return }
            apps.bringBack(app)
            if isAttempt { offerLeaving() }
        case .giveUp: leaveStay()
        }
    }
}
