import AppKit
import CoreAudio
import IslandCore

/// Knows which programs have the microphone on and can mute it. It asks CoreAudio and never listens, so it needs no permission.
@Observable
final class MicrophoneStore {
    /// Some programs only try the microphone for a moment.
    private static let patience = 0.5
    /// The device that Holm muted, in case it quits before it can undo that.
    private static let mutedKey = "mutedMicrophone"
    private static let system = AudioObjectID(kAudioObjectSystemObject)

    private(set) var programs: [String] = []
    private(set) var isMuted = false
    @ObservationIgnored var onChange: (([Activity]) -> Void)?
    @ObservationIgnored private let isLive: Bool
    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private var watched: Set<AudioObjectID> = []
    @ObservationIgnored private var device: AudioDeviceID?
    /// What Holm muted, and the level before if the device has no switch of its own.
    @ObservationIgnored private var silenced: (device: AudioDeviceID, level: Float32?)?
    private let refreshes = Schedule()
    @ObservationIgnored private lazy var listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
        MainActor.assumeIsolated { self?.refreshSoon() }
    }

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive else { return }
        undoLastRun()
        for selector in [kAudioHardwarePropertyProcessObjectList, kAudioHardwarePropertyDefaultInputDevice] { listen(to: Self.system, AudioProperty.address(selector)) }
        NotificationCenter.default.listen(for: NSApplication.willTerminateNotification) { [weak self] in
            // Only what Holm muted. The user may have muted it somewhere else.
            if self?.silenced != nil { self?.unmute() }
        }
        refresh()
    }

    // MARK: Muting

    func mute() {
        guard isLive, silenced == nil, let device else { return }
        if AudioProperty.canSet(Self.muteAddress, of: device), AudioProperty.set(UInt32(1), of: device, Self.muteAddress) {
            silenced = (device, nil)
        } else if AudioProperty.canSet(Self.levelAddress, of: device), let level = AudioProperty.value(of: device, Self.levelAddress, initial: Float32(0)),
                  AudioProperty.set(Float32(0), of: device, Self.levelAddress) {
            silenced = (device, level)
        } else {
            return
        }
        remember()
        refresh()
    }

    func unmute() {
        if let silenced {
            self.silenced = nil
            restore(silenced.device, to: silenced.level)
        } else if let device {
            // Muted by something else, and the button still promises to turn it on.
            restore(device, to: nil)
        }
        defaults.removeObject(forKey: Self.mutedKey)
        refresh()
    }

    private func restore(_ device: AudioDeviceID, to level: Float32?) {
        if let level {
            AudioProperty.set(level, of: device, Self.levelAddress)
        } else if AudioProperty.canSet(Self.muteAddress, of: device) {
            AudioProperty.set(UInt32(0), of: device, Self.muteAddress)
        }
    }

    private func remember() {
        guard let silenced, let name = AudioProperty.text(of: silenced.device, kAudioDevicePropertyDeviceUID) else { return }
        defaults.set(["device": name, "level": silenced.level.map { Double($0) } ?? -1] as [String: Any], forKey: Self.mutedKey)
    }

    private func undoLastRun() {
        guard let saved = defaults.dictionary(forKey: Self.mutedKey), let name = saved["device"] as? String else { return }
        defaults.removeObject(forKey: Self.mutedKey)
        let devices = AudioProperty.list(of: Self.system, AudioProperty.address(kAudioHardwarePropertyDevices))
        guard let device = devices.first(where: { AudioProperty.text(of: $0, kAudioDevicePropertyDeviceUID) == name }) else { return }
        restore(device, to: (saved["level"] as? Double).flatMap { $0 < 0 ? nil : Float32($0) })
    }

    // MARK: Watching

    private func refreshSoon() {
        refreshes.once(after: Self.patience) { [weak self] in self?.refresh() }
    }

    private func refresh() {
        let processes = AudioProperty.list(of: Self.system, AudioProperty.address(kAudioHardwarePropertyProcessObjectList))
        // A process that is gone has taken its listeners along.
        watched.formIntersection(processes)
        for process in processes where watched.insert(process).inserted { listen(to: process, Self.inputAddress) }
        let input = AudioProperty.value(of: Self.system, AudioProperty.address(kAudioHardwarePropertyDefaultInputDevice), initial: AudioDeviceID(0))
        if input != device { follow(input) }

        var found: [String] = []
        for process in processes where AudioProperty.value(of: process, Self.inputAddress, initial: UInt32(0)) == 1 {
            if let name = Self.name(of: process), !found.contains(name) { found.append(name) }
        }
        // Nobody listens anymore, so the next one should not find a dead microphone.
        if found.isEmpty, silenced != nil { return unmute() }
        let muted = silenced.map { $0.level != nil } == true || device.flatMap { AudioProperty.value(of: $0, Self.muteAddress, initial: UInt32(0)) } == 1
        guard found != programs || muted != isMuted else { return }
        programs = found
        isMuted = muted
        onChange?(MicrophoneUse.activities(for: found, isMuted: muted))
    }

    private func follow(_ input: AudioDeviceID?) {
        if let device {
            for address in Self.deviceAddresses {
                var address = address
                AudioObjectRemovePropertyListenerBlock(device, &address, .main, listener)
            }
        }
        // The new one is not muted, and the old one must not stay so.
        if let silenced {
            self.silenced = nil
            defaults.removeObject(forKey: Self.mutedKey)
            restore(silenced.device, to: silenced.level)
        }
        device = input
        guard let input else { return }
        for address in Self.deviceAddresses { listen(to: input, address) }
    }

    private func listen(to object: AudioObjectID, _ address: AudioObjectPropertyAddress) {
        var address = address
        AudioObjectAddPropertyListenerBlock(object, &address, .main, listener)
    }

    private static func name(of process: AudioObjectID) -> String? {
        guard let id = AudioProperty.value(of: process, AudioProperty.address(kAudioProcessPropertyPID), initial: pid_t(0)), id != getpid() else { return nil }
        var path = [CChar](repeating: 0, count: 4096)
        let length = proc_pidpath(id, &path, UInt32(path.count))
        guard length > 0 else { return nil }
        return MicrophoneUse.name(ofProgramAt: String(decoding: path.prefix(Int(length)).map { UInt8(bitPattern: $0) }, as: UTF8.self))
    }

    private static let inputAddress = AudioProperty.address(kAudioProcessPropertyIsRunningInput)
    private static let muteAddress = AudioProperty.address(kAudioDevicePropertyMute, scope: kAudioObjectPropertyScopeInput)
    private static let levelAddress = AudioProperty.address(kAudioDevicePropertyVolumeScalar, scope: kAudioObjectPropertyScopeInput)
    private static let deviceAddresses = [AudioProperty.address(kAudioDevicePropertyDeviceIsRunningSomewhere), muteAddress]
}
