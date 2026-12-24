import AudioToolbox
import CoreAudio
import Foundation
import IslandCore

struct AudioOutput: Identifiable, Equatable {
    var id: AudioDeviceID
    var name: String
    var symbol: String
    var isBuiltIn = false
    /// Only Bluetooth devices have one.
    var address: String?
}

/// System volume and output device through the public CoreAudio properties.
@Observable
final class AudioStore {
    private(set) var outputs: [AudioOutput] = []
    private(set) var current: AudioDeviceID?
    /// Missing for outputs that have no volume of their own, such as most displays.
    private(set) var volume: Double?
    /// Of the current output, if it has a battery and says how full it is.
    private(set) var battery: Double?

    /// Another output took over the sound.
    @ObservationIgnored var onNotice: ((Activity) -> Void)?
    /// The battery of an output that was just announced.
    @ObservationIgnored var onNoticeUpdate: ((Activity) -> Void)?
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
        Self.set(Float32(value), of: current, Self.volumeAddress)
        // Moving the slider up while muted should be heard, as with the volume keys.
        if value > 0 { unmute(current) }
    }

    /// Does what macOS would have done. Returns false for an output that leaves its volume to something else.
    func press(_ key: LevelKey, isFine: Bool) -> Bool {
        guard isLive, let current, volume != nil else { return false }
        guard key != .mute else { return toggleMute(current) }
        // `volume` is zero while muted, but the next step counts from the level behind it.
        guard let level = Self.value(of: current, Self.volumeAddress, initial: Float32(0)) else { return false }
        let next = LevelKey.step(from: Double(level), up: key.goesUp, isFine: isFine)
        setVolume(next)
        unmute(current)
        return true
    }

    private func toggleMute(_ device: AudioDeviceID) -> Bool {
        guard Self.canSet(Self.muteAddress, of: device),
              let old = Self.value(of: device, Self.muteAddress, initial: UInt32(0)),
              Self.set(UInt32(old == 1 ? 0 : 1), of: device, Self.muteAddress) else { return false }
        volume = Self.volume(of: device)
        return true
    }

    func select(_ output: AudioOutput) {
        guard isLive else {
            current = output.id
            return
        }
        if output.id != current { watch.choose(output.id) }
        Self.set(output.id, of: AudioObjectID(kAudioObjectSystemObject), Self.address(kAudioHardwarePropertyDefaultOutputDevice))
    }

    #if DEBUG
    func show(_ outputs: [AudioOutput], volume: Double?, battery: Double? = nil) {
        self.battery = battery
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
            battery = nil
        }
        if let output = outputs.first(where: { $0.id == current }),
           let notice = watch.notice(for: output.id, name: output.name, symbol: output.symbol, isBuiltIn: output.isBuiltIn) {
            onNotice?(notice)
            Task { await announceBattery(of: output, in: notice) }
        }
    }

    // MARK: Battery

    /// Asks again on its own only while somebody looks at it.
    func followBattery() async {
        while !Task.isCancelled {
            await readBattery()
            try? await Task.sleep(for: .seconds(60))
        }
    }

    private func readBattery() async {
        guard isLive, let output = outputs.first(where: { $0.id == current }), let address = output.address else { return }
        let level = await Task.detached { BluetoothReport.read().flatMap { HeadphoneBattery.level(in: $0, for: address) } }.value
        // Another output may have taken over in the meantime.
        if output.id == current, level != battery { battery = level }
    }

    /// Headphones say how full they are a moment after they connect.
    private func announceBattery(of output: AudioOutput, in notice: Activity) async {
        guard output.address != nil else { return }
        for pause in [0, 0.7, 1.2] {
            try? await Task.sleep(for: .seconds(pause))
            await readBattery()
            guard output.id == current else { return }
            guard let battery else { continue }
            var notice = notice
            notice.badge = battery.formatted(.percent.precision(.fractionLength(0)).locale(Locale(identifier: "en_US")))
            notice.progress = battery
            onNoticeUpdate?(notice)
            return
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
        Self.set(UInt32(0), of: device, Self.muteAddress)
    }

    private static func volume(of device: AudioDeviceID) -> Double? {
        guard canSet(volumeAddress, of: device), let level = value(of: device, volumeAddress, initial: Float32(0)) else { return nil }
        return value(of: device, muteAddress, initial: UInt32(0)) == 1 ? 0 : Double(level)
    }

    private static func output(for device: AudioDeviceID) -> AudioOutput? {
        let streams: [AudioStreamID] = list(of: device, address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeOutput))
        guard !streams.isEmpty, value(of: device, address(kAudioDevicePropertyIsHidden), initial: UInt32(0)) != 1 else { return nil }
        guard let title = text(of: device, kAudioObjectPropertyName) else { return nil }
        let transport = value(of: device, address(kAudioDevicePropertyTransportType), initial: UInt32(0))
        return AudioOutput(
            id: device, name: title, symbol: symbol(for: transport, name: title), isBuiltIn: transport == kAudioDeviceTransportTypeBuiltIn,
            address: text(of: device, kAudioDevicePropertyDeviceUID).flatMap(HeadphoneBattery.address)
        )
    }

    private static func text(of device: AudioDeviceID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = address(selector)
        var text: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &text) == noErr else { return nil }
        return text?.takeRetainedValue() as String?
    }

    private static func symbol(for transport: UInt32?, name: String) -> String {
        let isBluetooth = transport == kAudioDeviceTransportTypeBluetooth || transport == kAudioDeviceTransportTypeBluetoothLE
        // Their owner may have given them another name, and then they are headphones like all others.
        if isBluetooth, name.contains("AirPods") {
            return name.contains("Max") ? "airpods.max" : name.contains("Pro") ? "airpods.pro" : name.contains("AirPods 4") ? "airpods.gen4" : "airpods.gen3"
        }
        if isBluetooth, name.contains("Beats") { return "beats.headphones" }
        return switch transport {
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

    private static func canSet(_ address: AudioObjectPropertyAddress, of object: AudioObjectID) -> Bool {
        var address = address
        var isSettable = DarwinBoolean(false)
        return AudioObjectHasProperty(object, &address)
            && AudioObjectIsPropertySettable(object, &address, &isSettable) == noErr && isSettable.boolValue
    }

    @discardableResult
    private static func set<Value: BitwiseCopyable>(_ value: Value, of object: AudioObjectID, _ address: AudioObjectPropertyAddress) -> Bool {
        var address = address
        var value = value
        return AudioObjectSetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<Value>.size), &value) == noErr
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
