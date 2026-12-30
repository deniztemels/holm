import AppKit
import CoreGraphics
import IslandCore

/// The brightness of the built-in display. macOS has no public way to it, so an undocumented framework is asked,
/// and without that framework there simply is no brightness here.
@Observable
final class BrightnessStore {
    private(set) var level: Double?
    /// Somebody changed it, not the light sensor and not the charger.
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let services: DisplayServices?
    @ObservationIgnored private var display: CGDirectDisplayID?
    @ObservationIgnored private var watch = BrightnessWatch()
    @ObservationIgnored private var held: Task<Void, Never>?

    init(isLive: Bool = true) {
        services = isLive ? DisplayServices() : nil
    }

    func start() {
        guard services != nil else { return }
        findDisplay()
        // The lid was closed or opened.
        NotificationCenter.default.listen(for: NSApplication.didChangeScreenParametersNotification) { [weak self] in self?.findDisplay() }
    }

    /// Does what macOS would have done. Returns false where the brightness cannot be reached.
    func press(_ key: LevelKey, isFine: Bool) -> Bool {
        guard let services, let display, let old = services.level(of: display) else { return false }
        let next = LevelKey.step(from: old, up: key.goesUp, isFine: isFine)
        guard next == old || services.move(display, by: next - old) else { return false }
        level = next
        return true
    }

    /// macOS dims the display on battery. Nobody asked for that, so it is not shown.
    func powerDidChange() {
        watch.powerDidChange(at: ProcessInfo.processInfo.systemUptime)
        held?.cancel()
        held = nil
    }

    private func findDisplay() {
        guard let services else { return }
        let found = CGDirectDisplayID.online.first { CGDisplayIsBuiltin($0) != 0 && services.canChange($0) }
        guard found != display else { return }
        if let display { services.stopWatching(display) }
        display = found
        watch = BrightnessWatch()
        level = found.flatMap(services.level)
        guard let found, let level else { return }
        _ = watch.receive(level, at: ProcessInfo.processInfo.systemUptime)
        services.watch(found) { [weak self] in self?.receive($0) }
    }

    private func receive(_ new: Double) {
        level = new
        switch watch.receive(new, at: ProcessInfo.processInfo.systemUptime) {
        case .nothing: break
        case .soon: hold()
        case .now: onChange?()
        }
    }

    /// Waits once for the charger to explain the change. More changes do not make it wait longer.
    private func hold() {
        guard held == nil else { return }
        held = Task { [weak self] in
            try? await Task.sleep(for: .seconds(BrightnessWatch.hold))
            guard !Task.isCancelled, let self else { return }
            held = nil
            onChange?()
        }
    }

    #if DEBUG
    func show(_ level: Double) {
        self.level = level
        onChange?()
    }
    #endif
}

private extension CGDirectDisplayID {
    static var online: [CGDirectDisplayID] {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &displays, &count) == .success else { return [] }
        return Array(displays.prefix(Int(count)))
    }
}

/// The few functions of the framework, looked up while running. If one of them is missing, all of them are.
private final class DisplayServices {
    private typealias Get = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias Move = @convention(c) (CGDirectDisplayID, Float) -> Int32
    private typealias CanChange = @convention(c) (CGDirectDisplayID) -> Bool
    private typealias Callback = @convention(c) (CFNotificationCenter?, UnsafeMutableRawPointer?, CFNotificationName?, UnsafeRawPointer?, CFDictionary?) -> Void
    private typealias Watch = @convention(c) (CGDirectDisplayID, UnsafeMutableRawPointer?, Callback) -> Int32
    private typealias StopWatching = @convention(c) (CGDirectDisplayID, UnsafeMutableRawPointer?) -> Int32

    private let get: Get
    private let move: Move
    private let check: CanChange
    private let watch: Watch
    private let stopWatching: StopWatching
    private var onChange: ((Double) -> Void)?

    init?() {
        guard let handle = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY),
              let get = dlsym(handle, "DisplayServicesGetBrightness"),
              let move = dlsym(handle, "DisplayServicesSetBrightnessSmooth"),
              let canChange = dlsym(handle, "DisplayServicesCanChangeBrightness"),
              let watch = dlsym(handle, "DisplayServicesRegisterForBrightnessChangeNotifications"),
              let stopWatching = dlsym(handle, "DisplayServicesUnregisterForBrightnessChangeNotifications") else { return nil }
        self.get = unsafeBitCast(get, to: Get.self)
        self.move = unsafeBitCast(move, to: Move.self)
        check = unsafeBitCast(canChange, to: CanChange.self)
        self.watch = unsafeBitCast(watch, to: Watch.self)
        self.stopWatching = unsafeBitCast(stopWatching, to: StopWatching.self)
    }

    func canChange(_ display: CGDirectDisplayID) -> Bool { check(display) }

    func level(of display: CGDirectDisplayID) -> Double? {
        var level: Float = 0
        return get(display, &level) == 0 ? Double(level) : nil
    }

    /// Glides there like the keys do.
    func move(_ display: CGDirectDisplayID, by distance: Double) -> Bool { move(display, Float(distance)) == 0 }

    func watch(_ display: CGDirectDisplayID, onChange: @escaping (Double) -> Void) {
        self.onChange = onChange
        // Lives as long as the app, like the store that owns it.
        _ = watch(display, Unmanaged.passUnretained(self).toOpaque()) { _, observer, _, _, info in
            guard let observer, let value = (info as? [String: Any])?["value"] else { return }
            // Arrives as text or as a number.
            guard let level = (value as? NSNumber)?.doubleValue ?? (value as? String).flatMap(Double.init) else { return }
            let address = Int(bitPattern: observer)
            Task { @MainActor in
                guard let observer = UnsafeMutableRawPointer(bitPattern: address) else { return }
                Unmanaged<DisplayServices>.fromOpaque(observer).takeUnretainedValue().onChange?(level)
            }
        }
    }

    func stopWatching(_ display: CGDirectDisplayID) {
        _ = stopWatching(display, Unmanaged.passUnretained(self).toOpaque())
        onChange = nil
    }
}
