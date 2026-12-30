import Foundation

public struct BatteryState: Equatable, Sendable {
    public static let criticalLevel = 0.1
    /// Where the first word about it comes, as on an iPhone.
    public static let lowLevel = 0.2

    public var level: Double
    public var isPluggedIn: Bool
    /// Plugged in does not always mean this, such as at the limit of 80 %.
    public var isCharging: Bool
    /// Until the battery is empty, or full while it charges. macOS needs a few minutes to know, and says nothing until then.
    public var minutesLeft: Int?

    public init(level: Double, isPluggedIn: Bool, isCharging: Bool = false, minutesLeft: Int? = nil) {
        self.level = level
        self.isPluggedIn = isPluggedIn
        self.isCharging = isCharging
        self.minutesLeft = minutesLeft.flatMap { $0 > 0 ? $0 : nil }
    }

    /// Reads like `3h 20m`, `2h` or `45m`.
    public var timeLeft: String? {
        guard let minutesLeft else { return nil }
        let (hours, minutes) = minutesLeft.quotientAndRemainder(dividingBy: 60)
        return [hours > 0 ? "\(hours)h" : nil, minutes > 0 ? "\(minutes)m" : nil].compactMap(\.self).joined(separator: " ")
    }

    public var activities: [Activity] {
        guard level <= Self.criticalLevel, !isPluggedIn else { return [] }
        let percent = "\(Int((level * 100).rounded()))%"
        return [Activity(id: "battery", kind: .batteryCritical, title: "Low Battery", detail: "\(percent) left", badge: percent, progress: level)]
    }
}

/// Processor, memory and disk as fractions of what the Mac has.
public struct SystemReading: Equatable, Sendable {
    public static let processorLimit = 0.9
    public static let diskLimit = 0.95

    public var processor: Double
    public var memory: Double
    public var disk: Double

    public init(processor: Double, memory: Double, disk: Double) {
        self.processor = processor
        self.memory = memory
        self.disk = disk
    }

    public func activities(processorIsStrained: Bool) -> [Activity] {
        var list: [Activity] = []
        if processorIsStrained {
            list.append(Activity(
                id: "processor", kind: .systemStrained, title: "Processor is busy", detail: "Above 90% for two minutes", badge: "Busy"
            ))
        }
        if disk > Self.diskLimit {
            list.append(Activity(
                id: "disk", kind: .systemStrained, title: "Disk is almost full",
                detail: "\(Int((disk * 100).rounded(.down)))% used", badge: "Full"
            ))
        }
        return list
    }
}

/// Processor time since the Mac started, in ticks.
public struct ProcessorTicks: Equatable, Sendable {
    public var busy: UInt64
    public var total: UInt64

    public init(busy: UInt64, total: UInt64) {
        self.busy = busy
        self.total = total
    }

    /// Load between two readings. The counters wrap around, which must not look like a peak.
    public func load(since earlier: ProcessorTicks) -> Double {
        guard total > earlier.total, busy >= earlier.busy else { return 0 }
        return min(Double(busy - earlier.busy) / Double(total - earlier.total), 1)
    }
}
