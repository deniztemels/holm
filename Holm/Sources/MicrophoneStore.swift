import AppKit
import CoreAudio
import IslandCore

/// Knows which programs have the microphone on and can mute it. It asks CoreAudio and never listens, so it needs no permission.
@Observable
final class MicrophoneStore {
    /// Some programs only try the microphone for a moment.
    private static let patience = 0.5
    /// The devices that Holm muted, in case it quits before it can undo that.
    private static let mutedKey = "mutedMicrophone"
    private static let system = AudioObjectID(kAudioObjectSystemObject)

    private(set) var programs: [String] = []
    private(set) var isMuted = false
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let isLive: Bool
    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private var watched: Set<AudioObjectID> = []
    /// The microphones that programs listen to right now. Not always the one that is chosen in System Settings.
    @ObservationIgnored private var devices: Set<AudioDeviceID> = []
    /// What Holm muted, and the level before if the device has no switch of its own.
    @ObservationIgnored private var silenced: [AudioDeviceID: Float32?] = [:]
    private let refreshes = Schedule()
    @ObservationIgnored private lazy var listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
        MainActor.assumeIsolated { self?.somethingChanged() }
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
            self?.releaseAll()
        }
        refresh()
    }

    // MARK: Muting

    /// All of them or none, because half of it would still be heard.
    func mute() {
        guard isLive else { return }
        followDevices(of: listeningProcesses())
        guard !devices.isEmpty else { return }
        if devices.allSatisfy(silence) { remember() } else { releaseAll() }
        refresh()
    }

    func unmute() {
        // Also what was muted by something else, because the button promises to turn it on.
        let others = devices.subtracting(silenced.keys)
        releaseAll()
        others.forEach { restore($0, to: nil) }
        refresh()
    }

    /// Returns whether nothing can be heard through it.
    private func silence(_ device: AudioDeviceID) -> Bool {
        if isSilent(device) { return true }
        if AudioProperty.canSet(Self.muteAddress, of: device), AudioProperty.set(UInt32(1), of: device, Self.muteAddress) {
            silenced.updateValue(nil, forKey: device)
            return true
        }
        guard AudioProperty.canSet(Self.levelAddress, of: device), let level = AudioProperty.value(of: device, Self.levelAddress, initial: Float32(0)),
              AudioProperty.set(Float32(0), of: device, Self.levelAddress) else { return false }
        // Turned up again by something else, it still goes back to where it was at first.
        if silenced[device] == nil { silenced.updateValue(level, forKey: device) }
        return true
    }

    private func isSilent(_ device: AudioDeviceID) -> Bool {
        if AudioProperty.value(of: device, Self.muteAddress, initial: UInt32(0)) == 1 { return true }
        // A level of zero only counts if Holm chose it.
        guard let level = silenced[device], level != nil else { return false }
        return (AudioProperty.value(of: device, Self.levelAddress, initial: Float32(1)) ?? 1) < 0.01
    }

    /// Only what Holm muted. The user may have muted something else.
    private func releaseAll() {
        guard !silenced.isEmpty else { return }
        release(Set(silenced.keys))
        remember()
    }

    private func release(_ devices: Set<AudioDeviceID>) {
        for device in devices {
            guard let level = silenced.removeValue(forKey: device) else { continue }
            restore(device, to: level)
        }
    }

    private func restore(_ device: AudioDeviceID, to level: Float32?) {
        if let level {
            AudioProperty.set(level, of: device, Self.levelAddress)
        } else if AudioProperty.canSet(Self.muteAddress, of: device) {
            AudioProperty.set(UInt32(0), of: device, Self.muteAddress)
        }
    }

    private func remember() {
        let list = silenced.compactMap { device, level -> [String: Any]? in
            AudioProperty.text(of: device, kAudioDevicePropertyDeviceUID).map { ["device": $0, "level": level.map { Double($0) } ?? -1] }
        }
        if list.isEmpty { defaults.removeObject(forKey: Self.mutedKey) } else { defaults.set(list, forKey: Self.mutedKey) }
    }

    private func undoLastRun() {
        // Version 1.0 only remembered one.
        let saved = defaults.array(forKey: Self.mutedKey) as? [[String: Any]] ?? defaults.dictionary(forKey: Self.mutedKey).map { [$0] } ?? []
        guard !saved.isEmpty else { return }
        defaults.removeObject(forKey: Self.mutedKey)
        let devices = AudioProperty.list(of: Self.system, AudioProperty.address(kAudioHardwarePropertyDevices))
        for entry in saved {
            guard let name = entry["device"] as? String,
                  let device = devices.first(where: { AudioProperty.text(of: $0, kAudioDevicePropertyDeviceUID) == name }) else { continue }
            restore(device, to: (entry["level"] as? Double).flatMap { $0 < 0 ? nil : Float32($0) })
        }
    }

    // MARK: Watching

    private func somethingChanged() {
        // A call that changes its microphone must not be heard until the next look.
        if isMuted, !silenced.isEmpty { keepMuted() }
        refreshes.once(after: Self.patience) { [weak self] in self?.refresh() }
    }

    private func keepMuted() {
        let processes = listeningProcesses()
        guard !processes.isEmpty else { return }
        let old = devices
        followDevices(of: processes)
        let new = devices.subtracting(old)
        guard !new.isEmpty else { return }
        new.forEach { _ = silence($0) }
        remember()
    }

    private func refresh() {
        let processes = AudioProperty.list(of: Self.system, AudioProperty.address(kAudioHardwarePropertyProcessObjectList))
        // A process that is gone has taken its listeners along.
        watched.formIntersection(processes)
        for process in processes where watched.insert(process).inserted { [Self.inputAddress, Self.usedAddress].forEach { listen(to: process, $0) } }

        let listening = listeningProcesses(among: processes)
        var found: [String] = []
        for process in listening {
            if let name = Self.name(of: process), !found.contains(name) { found.append(name) }
        }
        // Nobody listens anymore, so the next one should not find a dead microphone.
        if found.isEmpty { releaseAll() }
        followDevices(of: listening)
        // What nobody uses anymore gets its sound back.
        let unused = Set(silenced.keys).subtracting(devices)
        if !unused.isEmpty {
            release(unused)
            remember()
        }
        let muted = !devices.isEmpty && devices.allSatisfy(isSilent)
        guard found != programs || muted != isMuted else { return }
        programs = found
        isMuted = muted
        onChange?()
    }

    /// Those with a name. The others are parts of macOS, and Holm itself.
    private func listeningProcesses(among processes: [AudioObjectID]? = nil) -> [AudioObjectID] {
        (processes ?? AudioProperty.list(of: Self.system, AudioProperty.address(kAudioHardwarePropertyProcessObjectList))).filter {
            AudioProperty.value(of: $0, Self.inputAddress, initial: UInt32(0)) == 1 && Self.name(of: $0) != nil
        }
    }

    private func followDevices(of processes: [AudioObjectID]) {
        let used = Set(processes.flatMap { AudioProperty.list(of: $0, Self.usedAddress) })
        let standard = AudioProperty.value(of: Self.system, AudioProperty.address(kAudioHardwarePropertyDefaultInputDevice), initial: AudioDeviceID(0))
        let next = MicrophoneUse.microphones(behind: used.map(Self.input), standard: standard == 0 ? nil : standard)
        for device in devices.subtracting(next) {
            for address in Self.deviceAddresses {
                var address = address
                AudioObjectRemovePropertyListenerBlock(device, &address, .main, listener)
            }
        }
        for device in next.subtracting(devices) { Self.deviceAddresses.forEach { listen(to: device, $0) } }
        devices = next
    }

    /// Calls often listen through a device that is made of others, and some apps through one that exists only in software.
    private static func input(_ device: AudioDeviceID) -> MicrophoneUse.Input {
        switch AudioProperty.value(of: device, AudioProperty.address(kAudioDevicePropertyTransportType), initial: UInt32(0)) {
        case kAudioDeviceTransportTypeAggregate, kAudioDeviceTransportTypeAutoAggregate:
            let parts = AudioProperty.list(of: device, AudioProperty.address(kAudioAggregateDevicePropertyActiveSubDeviceList))
            return .group(parts.filter { !AudioProperty.list(of: $0, AudioProperty.address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeInput)).isEmpty })
        case kAudioDeviceTransportTypeVirtual, nil: return .unclear
        default: return .microphone(device)
        }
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
    private static let usedAddress = AudioProperty.address(kAudioProcessPropertyDevices, scope: kAudioObjectPropertyScopeInput)
    private static let muteAddress = AudioProperty.address(kAudioDevicePropertyMute, scope: kAudioObjectPropertyScopeInput)
    private static let levelAddress = AudioProperty.address(kAudioDevicePropertyVolumeScalar, scope: kAudioObjectPropertyScopeInput)
    private static let deviceAddresses = [AudioProperty.address(kAudioDevicePropertyDeviceIsRunningSomewhere), muteAddress]
}
