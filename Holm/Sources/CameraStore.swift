import AppKit
import CoreMediaIO

/// Knows whether a camera is on. It asks macOS and never looks through one, so it needs no permission.
@Observable
final class CameraStore {
    /// Some apps only try a camera for a moment.
    private static let patience = 0.4

    /// The names of those that are on.
    private(set) var cameras: [String] = []
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let isLive: Bool
    @ObservationIgnored private var watched: Set<CMIOObjectID> = []
    private let refreshes = Schedule()
    @ObservationIgnored private lazy var listener: CMIOObjectPropertyListenerBlock = { [weak self] _, _ in
        MainActor.assumeIsolated { self?.refreshSoon() }
    }

    init(isLive: Bool = true) { self.isLive = isLive }

    func start() {
        guard isLive else { return }
        // The first question takes a moment, and the island should be there before that.
        refreshes.once(after: 1) { [weak self] in
            guard let self else { return }
            listen(to: CMIOObjectID(kCMIOObjectSystemObject), Self.devices)
            refresh()
        }
    }

    private func refreshSoon() {
        refreshes.once(after: Self.patience) { [weak self] in self?.refresh() }
    }

    private func refresh() {
        let all = Self.list()
        // A camera that was pulled out has taken its listener along.
        watched.formIntersection(all)
        for camera in all where watched.insert(camera).inserted { listen(to: camera, Self.isRunning) }
        show(all.filter { Self.value(of: $0, Self.isRunning) == 1 }.map { Self.name(of: $0) ?? "Camera" })
    }

    func show(_ cameras: [String]) {
        guard cameras != self.cameras else { return }
        self.cameras = cameras
        onChange?()
    }

    private func listen(to object: CMIOObjectID, _ address: CMIOObjectPropertyAddress) {
        var address = address
        CMIOObjectAddPropertyListenerBlock(object, &address, .main, listener)
    }

    private static func address(_ selector: Int) -> CMIOObjectPropertyAddress {
        CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(selector), mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
    }

    private static let devices = address(kCMIOHardwarePropertyDevices)
    private static let isRunning = address(kCMIODevicePropertyDeviceIsRunningSomewhere)

    private static func list() -> [CMIOObjectID] {
        var address = devices
        var size = UInt32(0), used = UInt32(0)
        let system = CMIOObjectID(kCMIOObjectSystemObject)
        guard CMIOObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var items = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        guard CMIOObjectGetPropertyData(system, &address, 0, nil, size, &used, &items) == noErr else { return [] }
        return Array(items.prefix(Int(used) / MemoryLayout<CMIOObjectID>.size))
    }

    private static func value(of object: CMIOObjectID, _ address: CMIOObjectPropertyAddress) -> UInt32? {
        var address = address
        var value = UInt32(0), used = UInt32(0)
        return CMIOObjectGetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &used, &value) == noErr ? value : nil
    }

    private static func name(of object: CMIOObjectID) -> String? {
        var address = address(kCMIOObjectPropertyName)
        var text: Unmanaged<CFString>?
        var used = UInt32(0)
        guard CMIOObjectGetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<Unmanaged<CFString>?>.size), &used, &text) == noErr else { return nil }
        return text?.takeRetainedValue() as String?
    }
}
