import Foundation
import IOKit.ps
import IslandCore

/// Battery through change notifications, everything else through polling that is slow unless someone looks.
@Observable
final class SystemStore {
    private(set) var battery: BatteryState?
    private(set) var reading = SystemReading(processor: 0, memory: 0, disk: 0)
    /// In bytes.
    private(set) var diskFree: Int64?

    /// Pages overlap while they slide, so everyone who looks is counted.
    private var watchers = 0 {
        didSet { if (watchers > 0) != (oldValue > 0) { poll() } }
    }
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored var onNoticeUpdate: ((Activity) -> Void)?
    /// The charger was just connected.
    @ObservationIgnored var onNotice: ((Activity) -> Void)?
    /// The charger was connected or taken away.
    @ObservationIgnored var onPowerChange: (() -> Void)?
    @ObservationIgnored private var power = PowerWatch()
    @ObservationIgnored private var watch = LoadWatch(threshold: SystemReading.processorLimit, duration: 120)
    @ObservationIgnored private var strain = StrainWatch()
    @ObservationIgnored private var lastTicks: ProcessorTicks?
    @ObservationIgnored private var lastActivities: [Activity] = []
    @ObservationIgnored private var processorIsStrained = false
    private let measurements = Schedule()
    private let diskMeasurements = Schedule()
    @ObservationIgnored private let isLive: Bool

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive else { return }
        lastTicks = Self.processorTicks()
        watchBattery()
        poll()
    }

    func beginWatching() { watchers += 1 }
    func endWatching() { watchers -= 1 }

    #if DEBUG
    func show(_ reading: SystemReading, battery: BatteryState?) {
        self.reading = reading
        self.battery = battery
        diskFree = 52_000_000_000
    }
    #endif

    private func poll() {
        guard isLive else { return }
        let isWatched = watchers > 0
        let interval = isWatched ? 2.0 : 30
        measurements.every(interval, tolerance: interval / 5) { [weak self] in self?.measure() }
        // A disk fills slowly, and macOS thinks for a while about what it could make room for.
        let diskInterval = isWatched ? 30.0 : 300
        diskMeasurements.every(diskInterval, tolerance: diskInterval / 5) { [weak self] in
            if let disk = await Self.disk(), !Task.isCancelled { self?.show(disk) }
        }
    }

    private func measure() {
        var next = reading
        if let ticks = Self.processorTicks() {
            // Two readings right after each other say nothing about the load.
            if let lastTicks, ticks.total > lastTicks.total {
                next.processor = ticks.load(since: lastTicks)
            }
            lastTicks = ticks
        }
        next.memory = Self.memoryUse() ?? next.memory
        if next != reading { reading = next }
        processorIsStrained = watch.isStrained(by: next.processor, at: .now)
        publish()
    }

    private func show(_ disk: Disk) {
        reading.disk = 1 - Double(disk.free) / Double(disk.total)
        diskFree = disk.free
        publish()
    }

    private func publish() {
        let list = (battery?.activities ?? []) + strain.activities(for: reading, processorIsStrained: processorIsStrained, at: .now)
        guard list != lastActivities else { return }
        lastActivities = list
        onChange?(list)
    }

    // MARK: Battery

    private func watchBattery() {
        let context = Unmanaged.passUnretained(self).toOpaque()
        let callback: IOPowerSourceCallbackType = { context in
            guard let context else { return }
            let store = Unmanaged<SystemStore>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { store.readBattery() }
        }
        if let source = IOPSNotificationCreateRunLoopSource(callback, context)?.takeRetainedValue() {
            // Lives as long as the app, like this store.
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
        }
        readBattery()
    }

    private func readBattery() {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return }
        let wasPluggedIn = battery?.isPluggedIn
        battery = sources.lazy
            .compactMap { IOPSGetPowerSourceDescription(info, $0)?.takeUnretainedValue() as? [String: Any] }
            .first { $0[kIOPSTypeKey] as? String == kIOPSInternalBatteryType }
            .flatMap { source in
                guard let current = source[kIOPSCurrentCapacityKey] as? Double,
                      let maximum = source[kIOPSMaxCapacityKey] as? Double, maximum > 0 else { return nil }
                let isPluggedIn = source[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
                // Plugged in without charging, such as at the limit of 80 %, there is nothing to wait for.
                let isCharging = source[kIOPSIsChargingKey] as? Bool == true
                let time = isCharging ? kIOPSTimeToFullChargeKey : isPluggedIn ? nil : kIOPSTimeToEmptyKey
                return BatteryState(level: current / maximum, isPluggedIn: isPluggedIn, isCharging: isCharging, minutesLeft: time.flatMap { source[$0] as? Int })
            }
        if let wasPluggedIn, let battery, battery.isPluggedIn != wasPluggedIn { onPowerChange?() }
        if let notice = power.notice(for: battery) { onNotice?(notice) }
        publish()
        if let update = power.update { onNoticeUpdate?(update) }
    }

    // MARK: Measurements

    private static func processorTicks() -> ProcessorTicks? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let (user, system, idle, nice) = info.cpu_ticks
        let busy = UInt64(user) + UInt64(system) + UInt64(nice)
        return ProcessorTicks(busy: busy, total: busy + UInt64(idle))
    }

    /// Counts the same pages as "Memory Used" in Activity Monitor: app memory, wired and compressed.
    private static func memoryUse() -> Double? {
        var info = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let app = max(Int64(info.internal_page_count) - Int64(info.purgeable_count), 0)
        let pages = app + Int64(info.wire_count) + Int64(info.compressor_page_count)
        return Double(pages) * Double(getpagesize()) / Double(ProcessInfo.processInfo.physicalMemory)
    }

    private nonisolated struct Disk { var free: Int64, total: Int }

    /// Takes several milliseconds, so the island must not wait for it.
    @concurrent private nonisolated static func disk() async -> Disk? {
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]
        guard let values = try? URL(filePath: "/").resourceValues(forKeys: keys),
              let total = values.volumeTotalCapacity, total > 0,
              let available = values.volumeAvailableCapacityForImportantUsage else { return nil }
        return Disk(free: available, total: total)
    }
}
