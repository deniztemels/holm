import AppKit
import CoreAudio
import IslandCore

/// Knows which app listens to the microphone, never what it hears. CoreAudio tells that without a permission.
@Observable
final class MicrophoneStore {
    /// Name of the app that listens.
    private(set) var listener: String?

    @ObservationIgnored private let isLive: Bool
    @ObservationIgnored private var watched: Set<AudioObjectID> = []
    @ObservationIgnored private lazy var block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
        MainActor.assumeIsolated { self?.refresh() }
    }

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive else { return }
        var address = Self.address(kAudioHardwarePropertyProcessObjectList)
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, block)
        refresh()
    }

    #if DEBUG
    func show(_ listener: String?) { self.listener = listener }
    #endif

    private func refresh() {
        let processes = Self.processes()
        var address = Self.address(kAudioProcessPropertyIsRunningInput)
        // A process that ended takes its listener with it.
        for process in processes where !watched.contains(process) {
            AudioObjectAddPropertyListenerBlock(process, &address, .main, block)
        }
        watched = Set(processes)
        let listening = processes.filter { Self.isListening($0) }
        let bundles = Dictionary(listening.compactMap { process in Self.bundle(of: process).map { ($0, process) } }, uniquingKeysWith: { first, _ in first })
        let name = MicrophoneUse.listener(among: Array(bundles.keys)).map { bundle in
            // Helpers of a browser have no name that means anything to a person.
            NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first { $0.activationPolicy == .regular }?.localizedName ?? "An app"
        }
        if name != listener { listener = name }
    }

    private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }

    private static func processes() -> [AudioObjectID] {
        var address = address(kAudioHardwarePropertyProcessObjectList)
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size = UInt32(0)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var list = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &list) == noErr else { return [] }
        return Array(list.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }

    private static func isListening(_ process: AudioObjectID) -> Bool {
        var address = address(kAudioProcessPropertyIsRunningInput)
        var value = UInt32(0)
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(process, &address, 0, nil, &size, &value) == noErr && value == 1
    }

    private static func bundle(of process: AudioObjectID) -> String? {
        var address = address(kAudioProcessPropertyBundleID)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(process, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }
}
