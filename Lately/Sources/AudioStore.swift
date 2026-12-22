import AudioToolbox
import CoreAudio
import Foundation
import IslandCore

struct AudioOutput: Identifiable, Equatable {
    var id: AudioDeviceID
    var name: String
    var symbol: String
    var isBuiltIn = false
}

/// System volume and output device through the public CoreAudio properties.
@Observable
final class AudioStore {
    private(set) var outputs: [AudioOutput] = []
    private(set) var current: AudioDeviceID?
    /// Missing for outputs that have no volume of their own, such as most displays.
    private(set) var volume: Double?

    /// Another output took over the sound.
    @ObservationIgnored var onNotice: ((Activity) -> Void)?
    /// Something else moved the volume, such as the keys.
    @ObservationIgnored var onVolumeChange: (() -> Void)?
    @ObservationIgnored private var watch = OutputWatch()
    @ObservationIgnored private let isLive: Bool
    @ObservationIgnored private var watchedDevice: AudioDeviceID?
    @ObservationIgnored private lazy var deviceListener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
        MainActor.assumeIsolated { self?.refresh() }
    }
    /// Speaks with every step of the volume, so it must not go through all devices.
    @ObservationIgnored private lazy var volumeListener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
        MainActor.assumeIsolated { self?.readVolume() }
    }

    init(isLive: Bool = true) {
        self.isLive = isLive
    }

    func start() {
        guard isLive else { return }
        for selector in [kAudioHardwarePropertyDefaultOutputDevice, kAudioHardwarePropertyDevices] {
            var address = Self.address(selector)
            AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, deviceListener)
        }
        refresh()
    }

    func setVolume(_ value: Double) {
        guard let current, volume != nil else { return }
        volume = value
        guard isLive else { return }
        var level = Float32(value)
        var address = Self.volumeAddress
        AudioObjectSetPropertyData(current, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &level)
        // Moving the slider up while muted should be heard, as with the volume keys.
        if value > 0 { unmute(current) }
    }

    /// Does what macOS would have done. Returns false for an output that leaves its volume to something else.
    func press(_ key: VolumeKey, isFine: Bool) -> Bool {
        guard isLive, let current, volume != nil else { return false }
        guard key != .mute else { return toggleMute(current) }
        // `volume` is zero while muted, but the next step counts from the level behind it.
        guard let level = Self.value(of: current, Self.volumeAddress, initial: Float32(0)) else { return false }
        let next = VolumeKey.step(from: Double(level), up: key == .up, isFine: isFine)
        setVolume(next)
        unmute(current)
        return true
    }

    private func toggleMute(_ device: AudioDeviceID) -> Bool {
        var address = Self.muteAddress
        var isSettable = DarwinBoolean(false)
        guard AudioObjectHasProperty(device, &address), AudioObjectIsPropertySettable(device, &address, &isSettable) == noErr, isSettable.boolValue,
              let old = Self.value(of: device, address, initial: UInt32(0)) else { return false }
        var isMuted = UInt32(old == 1 ? 0 : 1)
        guard AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &isMuted) == noErr else { return false }
        volume = Self.volume(of: device)
        return true
    }

    func select(_ output: AudioOutput) {
        guard isLive else {
            current = output.id
            return
        }
        if output.id != current { watch.choose(output.id) }
        var device = output.id
        var address = Self.address(kAudioHardwarePropertyDefaultOutputDevice)
        AudioObjectSetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &device
        )
    }

    #if DEBUG
    func show(_ outputs: [AudioOutput], volume: Double?) {
        self.outputs = outputs
        current = outputs.first?.id
        self.volume = volume
    }
    #endif

    // MARK: Reading

    private func refresh() {
        let system = AudioObjectID(kAudioObjectSystemObject)
        let found = Self.list(of: system, Self.address(kAudioHardwarePropertyDevices)).compactMap(Self.output)
        if found != outputs { outputs = found }
        let device = Self.value(of: system, Self.address(kAudioHardwarePropertyDefaultOutputDevice), initial: AudioDeviceID(0))
        if device == current {
            readVolume()
        } else {
            // Another output has another volume, and that is no change.
            current = device
            watchVolume()
            volume = current.flatMap(Self.volume)
        }
        if let output = outputs.first(where: { $0.id == current }),
           let notice = watch.notice(for: output.id, name: output.name, symbol: output.symbol, isBuiltIn: output.isBuiltIn) {
            onNotice?(notice)
        }
    }

    private func readVolume() {
        let old = volume
        volume = current.flatMap(Self.volume)
        // A value the hardware rounded is no change either.
        if let old, let volume, abs(volume - old) > 0.008 { onVolumeChange?() }
    }

    private func watchVolume() {
        guard current != watchedDevice else { return }
        for (device, isNew) in [(watchedDevice, false), (current, true)] {
            guard let device else { continue }
            for base in [Self.volumeAddress, Self.muteAddress] {
                var address = base
                if isNew {
                    AudioObjectAddPropertyListenerBlock(device, &address, .main, volumeListener)
                } else {
                    AudioObjectRemovePropertyListenerBlock(device, &address, .main, volumeListener)
                }
            }
        }
        watchedDevice = current
    }

    private func unmute(_ device: AudioDeviceID) {
        guard Self.value(of: device, Self.muteAddress, initial: UInt32(0)) == 1 else { return }
        var address = Self.muteAddress
        var isMuted = UInt32(0)
        AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &isMuted)
    }

    private static func volume(of device: AudioDeviceID) -> Double? {
        var address = volumeAddress
        var isSettable = DarwinBoolean(false)
        guard AudioObjectHasProperty(device, &address),
              AudioObjectIsPropertySettable(device, &address, &isSettable) == noErr, isSettable.boolValue,
              let level = value(of: device, address, initial: Float32(0)) else { return nil }
        return value(of: device, muteAddress, initial: UInt32(0)) == 1 ? 0 : Double(level)
    }

    private static func output(for device: AudioDeviceID) -> AudioOutput? {
        let streams: [AudioStreamID] = list(of: device, address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeOutput))
        guard !streams.isEmpty, value(of: device, address(kAudioDevicePropertyIsHidden), initial: UInt32(0)) != 1 else { return nil }
        var nameAddress = address(kAudioObjectPropertyName)
        var name: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(device, &nameAddress, 0, nil, &size, &name) == noErr,
              let title = name?.takeRetainedValue() as String? else { return nil }
        let transport = value(of: device, address(kAudioDevicePropertyTransportType), initial: UInt32(0))
        return AudioOutput(id: device, name: title, symbol: symbol(for: transport), isBuiltIn: transport == kAudioDeviceTransportTypeBuiltIn)
    }

    private static func symbol(for transport: UInt32?) -> String {
        switch transport {
        case kAudioDeviceTransportTypeBuiltIn: "laptopcomputer"
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE: "headphones"
        case kAudioDeviceTransportTypeHDMI, kAudioDeviceTransportTypeDisplayPort: "display"
        case kAudioDeviceTransportTypeAirPlay: "airplay.audio"
        default: "hifispeaker"
        }
    }

    // MARK: Properties

    private static let volumeAddress = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, scope: kAudioObjectPropertyScopeOutput)
    private static let muteAddress = address(kAudioDevicePropertyMute, scope: kAudioObjectPropertyScopeOutput)

    private static func address(
        _ selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private static func value<Value: BitwiseCopyable>(
        of object: AudioObjectID, _ address: AudioObjectPropertyAddress, initial: Value
    ) -> Value? {
        var address = address
        var value = initial
        var size = UInt32(MemoryLayout<Value>.size)
        return AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr ? value : nil
    }

    private static func list(of object: AudioObjectID, _ address: AudioObjectPropertyAddress) -> [AudioObjectID] {
        var address = address
        var size = UInt32(0)
        guard AudioObjectGetPropertyDataSize(object, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var items = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &items) == noErr else { return [] }
        return Array(items.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }
}
