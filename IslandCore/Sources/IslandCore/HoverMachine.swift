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

    public static let enterDelay = 0.12
    public static let exitDelay = 0.25
    public static let announcementDuration = 4.0
    /// How long the result of a drop stays visible.
    public static let receiptDuration = 1.6

    public private(set) var phase = Phase.closed
    public private(set) var nextDeadline: Double?
    /// Off when the user turns hovering off in Settings. Announcements still wait for the pointer.
    public var peeksOnHover = true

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
            if pointer == .over, peeksOnHover, !needsExit {
                nextDeadline = nextDeadline ?? now + Self.enterDelay
            } else {
                nextDeadline = nil
            }
        case .peek:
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
        case .receiving, .open:
            break
        }
    }

    public mutating func tick(at now: Double) {
        guard let deadline = nextDeadline, now >= deadline else { return }
        nextDeadline = nil
        switch phase {
        case .closed: phase = .peek
        case .peek, .announcement, .receiving: phase = .closed
        case .open: break
        }
    }

    /// Never interrupts something the user opened.
    public mutating func announce(at now: Double) {
        guard phase == .closed || phase == .announcement else { return }
        phase = .announcement
        needsExit = false
        if pointer == .outside {
            nextDeadline = now + Self.announcementDuration
            remainingAnnouncement = nil
        } else {
            nextDeadline = nil
            remainingAnnouncement = Self.announcementDuration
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

    public mutating func open() {
        phase = .open
        nextDeadline = nil
        remainingAnnouncement = nil
    }

    public mutating func close() {
        phase = .closed
        nextDeadline = nil
        remainingAnnouncement = nil
        needsExit = pointer != .outside
    }
}
