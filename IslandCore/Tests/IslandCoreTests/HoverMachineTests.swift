import Testing
@testable import IslandCore

struct HoverMachineTests {
    private func peeking() -> HoverMachine {
        var machine = HoverMachine()
        machine.movePointer(to: .over, at: 0)
        machine.tick(at: 0.12)
        return machine
    }

    @Test func fastPassDoesNotPeek() {
        var machine = HoverMachine()
        machine.movePointer(to: .over, at: 0)
        machine.tick(at: 0.08)
        machine.movePointer(to: .outside, at: 0.1)
        machine.tick(at: 1)
        #expect(machine.phase == .closed)
        #expect(machine.nextDeadline == nil)
    }

    @Test func restingPeeksWithoutFurtherMovement() {
        var machine = HoverMachine()
        machine.movePointer(to: .over, at: 0)
        #expect(machine.nextDeadline == 0.12)
        machine.movePointer(to: .over, at: 0.1)
        #expect(machine.nextDeadline == 0.12)
        machine.tick(at: 0.12)
        #expect(machine.phase == .peek)
    }

    @Test func marginDoesNotEnterButKeepsPeek() {
        var machine = HoverMachine()
        machine.movePointer(to: .near, at: 0)
        #expect(machine.nextDeadline == nil)
        machine = peeking()
        machine.movePointer(to: .near, at: 1)
        #expect(machine.nextDeadline == nil)
        #expect(machine.phase == .peek)
    }

    @Test func jitterAtTheEdgeKeepsPeek() {
        var machine = peeking()
        for step in 0..<20 {
            let now = 1 + Double(step) * 0.1
            machine.movePointer(to: step.isMultiple(of: 2) ? .outside : .near, at: now)
            machine.tick(at: now + 0.09)
            #expect(machine.phase == .peek)
        }
    }

    @Test func leavingClosesAfterADelay() {
        var machine = peeking()
        machine.movePointer(to: .outside, at: 1)
        machine.tick(at: 1.2)
        #expect(machine.phase == .peek)
        machine.tick(at: 1.25)
        #expect(machine.phase == .closed)
    }

    @Test func announcementEndsByItself() {
        var machine = HoverMachine()
        machine.announce(at: 0)
        #expect(machine.phase == .announcement)
        machine.tick(at: 3.9)
        #expect(machine.phase == .announcement)
        machine.tick(at: 4)
        #expect(machine.phase == .closed)
    }

    @Test func hoverPausesAnAnnouncement() {
        var machine = HoverMachine()
        machine.announce(at: 0)
        machine.movePointer(to: .over, at: 1)
        machine.tick(at: 60)
        #expect(machine.phase == .announcement)
        machine.movePointer(to: .outside, at: 60)
        #expect(machine.nextDeadline == 63)
        machine.tick(at: 63)
        #expect(machine.phase == .closed)
    }

    @Test func announcementUnderThePointerWaits() {
        var machine = HoverMachine()
        machine.movePointer(to: .over, at: 0)
        machine.announce(at: 0.05)
        #expect(machine.nextDeadline == nil)
        #expect(machine.phase == .announcement)
    }

    @Test func leavingWhileOpenChangesNothing() {
        var machine = peeking()
        machine.open()
        machine.movePointer(to: .outside, at: 5)
        machine.tick(at: 60)
        #expect(machine.phase == .open)
        machine.announce(at: 61)
        #expect(machine.phase == .open)
    }

    @Test func closingUnderThePointerDoesNotPeekAgain() {
        var machine = peeking()
        machine.open()
        machine.close()
        machine.movePointer(to: .over, at: 5)
        machine.tick(at: 6)
        #expect(machine.phase == .closed)
        machine.movePointer(to: .outside, at: 7)
        machine.movePointer(to: .over, at: 8)
        machine.tick(at: 8.12)
        #expect(machine.phase == .peek)
    }

    @Test func hoverCanBeTurnedOff() {
        var machine = HoverMachine()
        machine.hoverAction = .nothing
        machine.movePointer(to: .over, at: 0)
        machine.tick(at: 1)
        #expect(machine.phase == .closed)
    }

    @Test func dropAreaClosesAfterTheReceipt() {
        var machine = peeking()
        machine.beginDrop()
        machine.movePointer(to: .outside, at: 1)
        machine.tick(at: 30)
        #expect(machine.phase == .receiving)
        machine.endDrop(accepted: true, at: 30)
        machine.tick(at: 31)
        #expect(machine.phase == .receiving)
        machine.tick(at: 31.6)
        #expect(machine.phase == .closed)
    }

    @Test func anOpenPanelStaysOpenDuringADrop() {
        var machine = HoverMachine()
        machine.open()
        machine.beginDrop()
        machine.endDrop(accepted: true, at: 1)
        machine.tick(at: 60)
        #expect(machine.phase == .open)
    }

    @Test func openingOnHoverClosesWithThePointer() {
        var machine = HoverMachine()
        machine.hoverAction = .open
        machine.movePointer(to: .over, at: 0)
        machine.tick(at: HoverMachine.enterDelay)
        #expect(machine.phase == .open)
        #expect(machine.closesOnExit)
        machine.movePointer(to: .outside, at: 1)
        machine.movePointer(to: .over, at: 1.1)
        #expect(machine.nextDeadline == nil)
        machine.movePointer(to: .outside, at: 2)
        machine.tick(at: 2 + HoverMachine.exitDelay)
        #expect(machine.phase == .closed)
        #expect(!machine.closesOnExit)
    }

    private func hoveredOpen() -> HoverMachine {
        var machine = HoverMachine()
        machine.hoverAction = .open
        machine.movePointer(to: .over, at: 0)
        machine.tick(at: HoverMachine.enterDelay)
        return machine
    }

    @Test func aPinnedPanelStaysWithoutThePointer() {
        var machine = hoveredOpen()
        // The pull ends below the island, where the pointer already counts as gone.
        machine.movePointer(to: .outside, at: 1)
        machine.pin()
        #expect(machine.nextDeadline == nil)
        machine.tick(at: 60)
        #expect(machine.phase == .open)
        machine.open()
        #expect(machine.isPinned)
        machine.close()
        #expect(!machine.isPinned)
        #expect(machine.phase == .closed)
    }

    @Test func anUnpinnedPanelGoesWithThePointer() {
        var machine = hoveredOpen()
        machine.pin()
        machine.unpin(at: 1)
        #expect(machine.phase == .open)
        #expect(machine.nextDeadline == nil)
        machine.movePointer(to: .outside, at: 2)
        machine.tick(at: 2 + HoverMachine.exitDelay)
        #expect(machine.phase == .closed)
    }

    @Test func onlyAnOpenPanelCanBePinned() {
        var machine = HoverMachine()
        machine.pin()
        #expect(!machine.isPinned)
    }

    @Test func usingAHoveredPanelKeepsItOpen() {
        var machine = HoverMachine()
        machine.hoverAction = .open
        machine.movePointer(to: .over, at: 0)
        machine.tick(at: HoverMachine.enterDelay)
        machine.open()
        machine.movePointer(to: .outside, at: 1)
        #expect(machine.nextDeadline == nil)
        #expect(machine.phase == .open)
    }
}
