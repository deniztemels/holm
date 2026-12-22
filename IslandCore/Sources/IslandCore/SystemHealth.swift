import Foundation

public struct BatteryState: Equatable, Sendable {
    public static let criticalLevel = 0.1

    public var level: Double
    public var isPluggedIn: Bool

    public init(level: Double, isPluggedIn: Bool) {
        self.level = level
        self.isPluggedIn = isPluggedIn
    }

    public var activities: [Activity] {
        guard level <= Self.criticalLevel, !isPluggedIn else { return [] }
        let percent = "\(Int((level * 100).rounded()))%"
        return [Activity(id: "battery", kind: .batteryCritical, title: "Battery is low", detail: "\(percent) left", badge: percent)]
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
