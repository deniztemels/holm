import Foundation

/// Decides how far the island is open. Holds no timers: callers pass the time in
/// and call `tick` when `nextDeadline` is reached.
public struct HoverMachine: Equatable, Sendable {
    public enum Phase: Equatable, Sendable {
        case closed
        case announcement
        case peek
        /// Waiting for files that are being dragged.
        case receiving
        case open
    }

    public enum Pointer: Equatable, Sendable {
        case outside
        /// In the margin around the shape. Enough to stay, not enough to enter.
        case near
        case over
    }

    /// What resting on the closed island does.
    public enum Action: String, CaseIterable, Sendable {
        case peek, open, nothing
    }

    public static let enterDelay = 0.12
    public static let exitDelay = 0.25
    public static let announcementDuration = 4.0
    public static let noticeDuration = 2.4
    /// Long enough to reach for a new screenshot and drag it away.
    public static let screenshotDuration = 5.0
    /// How long the result of a drop stays visible.
    public static let receiptDuration = 1.6

    public private(set) var phase = Phase.closed
    public private(set) var nextDeadline: Double?
    /// The user's choice. Announcements wait for the pointer in every case.
    public var hoverAction = Action.peek
    /// True while the panel is only open because the pointer rests on it.
    public private(set) var closesOnExit = false

    /// Pulled down by the user: the panel stays, whatever is clicked elsewhere.
    public private(set) var isPinned = false

    private var pointer = Pointer.outside
    /// What is left of an announcement while the pointer rests on it.
    private var remainingAnnouncement: Double?
    /// After closing under the pointer, the island stays shut until the pointer has left once.
    private var needsExit = false

    public init() {}

    public mutating func movePointer(to pointer: Pointer, at now: Double) {
        self.pointer = pointer
        if pointer == .outside { needsExit = false }
        switch phase {
        case .closed:
            if pointer == .over, hoverAction != .nothing, !needsExit {
                nextDeadline = nextDeadline ?? now + Self.enterDelay
            } else {
                nextDeadline = nil
            }
        case .open where !closesOnExit:
            break
        case .peek, .open:
            if pointer == .outside {
                nextDeadline = nextDeadline ?? now + Self.exitDelay
            } else {
                nextDeadline = nil
            }
        case .announcement:
            if pointer == .outside {
                if let remainingAnnouncement {
                    nextDeadline = now + max(remainingAnnouncement, Self.exitDelay)
                    self.remainingAnnouncement = nil
                }
            } else if let deadline = nextDeadline {
                remainingAnnouncement = deadline - now
                nextDeadline = nil
            }
        case .receiving:
            break
        }
    }

    public mutating func tick(at now: Double) {
        guard let deadline = nextDeadline, now >= deadline else { return }
        nextDeadline = nil
        switch phase {
        case .closed:
            closesOnExit = hoverAction == .open
            phase = closesOnExit ? .open : .peek
        case .peek, .announcement, .receiving, .open:
            closesOnExit = false
            phase = .closed
        }
    }

    /// Never interrupts something the user opened.
    /// An answer to something the user just did may take the place of the quick look.
    public mutating func announce(at now: Double, for duration: Double = announcementDuration, isAnswer: Bool = false) {
        guard phase == .closed || phase == .announcement || (isAnswer && phase == .peek) else { return }
        phase = .announcement
        needsExit = false
        if pointer == .outside {
            nextDeadline = now + duration
            remainingAnnouncement = nil
        } else {
            nextDeadline = nil
            remainingAnnouncement = duration
        }
    }

    /// An open panel takes the files itself.
    public mutating func beginDrop() {
        guard phase != .open else { return }
        phase = .receiving
        nextDeadline = nil
        remainingAnnouncement = nil
    }

    public mutating func endDrop(accepted: Bool, at now: Double) {
        guard phase == .receiving else { return }
        needsExit = pointer != .outside
        nextDeadline = now + (accepted ? Self.receiptDuration : Self.exitDelay)
    }

    /// Asked for by the user, so it stays open without the pointer.
    public mutating func open() {
        phase = .open
        closesOnExit = false
        nextDeadline = nil
        remainingAnnouncement = nil
    }

    /// Leaves the keyboard where it is, because the user may go on typing in another app.
    public mutating func pin() {
        guard phase == .open else { return }
        isPinned = true
        closesOnExit = false
        nextDeadline = nil
    }

    /// From here on the panel goes when the pointer does.
    public mutating func unpin(at now: Double) {
        guard isPinned else { return }
        isPinned = false
        closesOnExit = true
        movePointer(to: pointer, at: now)
    }

    public mutating func close() {
        phase = .closed
        closesOnExit = false
        isPinned = false
        nextDeadline = nil
        remainingAnnouncement = nil
        needsExit = pointer != .outside
    }
}
