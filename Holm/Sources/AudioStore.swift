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
    /// While the music gets quieter by itself.
    @ObservationIgnored private var fade: (device: AudioDeviceID, start: Double, level: Double)?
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
            var address = AudioProperty.address(selector)
            AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, deviceListener)
        }
        refresh()
    }

    func setVolume(_ value: Double) {
        guard let current, volume != nil else { return }
        // Somebody is awake and decides.
        fade = nil
        volume = value
        guard isLive else { return }
        AudioProperty.set(Float32(value), of: current, Self.volumeAddress)
        // Moving the slider up while muted should be heard, as with the volume keys.
        if value > 0 { unmute(current) }
    }

    // MARK: Getting quieter

    /// Returns false for an output without a volume, or a silent one.
    func beginFade() -> Bool {
        guard let current, let volume, volume > 0 else { return false }
        fade = (current, volume, volume)
        return true
    }

    /// A part of the volume from the beginning. Returns false once somebody else moved it.
    func fade(to part: Double) -> Bool {
        guard var fade, fade.device == current else { return false }
        fade.level = fade.start * part
        self.fade = fade
        volume = fade.level
        if isLive { AudioProperty.set(Float32(fade.level), of: fade.device, Self.volumeAddress) }
        return true
    }

    /// The volume is as it was before. Without a fade nothing happens.
    func endFade(restores: Bool = true) {
        guard let fade else { return }
        self.fade = nil
        guard restores else { return }
        if fade.device == current { volume = fade.start }
        if isLive { AudioProperty.set(Float32(fade.start), of: fade.device, Self.volumeAddress) }
    }

    /// Does what macOS would have done. Returns false for an output that leaves its volume to something else.
    func press(_ key: LevelKey, isFine: Bool) -> Bool {
        guard isLive, let current, volume != nil else { return false }
        guard key != .mute else { return toggleMute(current) }
        // `volume` is zero while muted, but the next step counts from the level behind it.
        guard let level = AudioProperty.value(of: current, Self.volumeAddress, initial: Float32(0)) else { return false }
        let next = LevelKey.step(from: Double(level), up: key.goesUp, isFine: isFine)
        setVolume(next)
        unmute(current)
        return true
    }

    private func toggleMute(_ device: AudioDeviceID) -> Bool {
        guard AudioProperty.canSet(Self.muteAddress, of: device),
              let old = AudioProperty.value(of: device, Self.muteAddress, initial: UInt32(0)),
              AudioProperty.set(UInt32(old == 1 ? 0 : 1), of: device, Self.muteAddress) else { return false }
        volume = Self.volume(of: device)
        return true
    }

    func select(_ output: AudioOutput) {
        guard isLive else {
            current = output.id
            return
        }
        if output.id != current { watch.choose(output.id) }
        AudioProperty.set(output.id, of: AudioObjectID(kAudioObjectSystemObject), AudioProperty.address(kAudioHardwarePropertyDefaultOutputDevice))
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
        let found = AudioProperty.list(of: system, AudioProperty.address(kAudioHardwarePropertyDevices)).compactMap(Self.output)
        if found != outputs { outputs = found }
        let device = AudioProperty.value(of: system, AudioProperty.address(kAudioHardwarePropertyDefaultOutputDevice), initial: AudioDeviceID(0))
        if device == current {
            readVolume()
        } else {
            // The old one gets its volume back.
            endFade()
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
        if let fade {
            // Headphones only know a few steps, so a small difference is their own.
            guard let volume, abs(volume - fade.level) > 0.07 else { return }
            self.fade = nil
        }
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
        guard AudioProperty.value(of: device, Self.muteAddress, initial: UInt32(0)) == 1 else { return }
        AudioProperty.set(UInt32(0), of: device, Self.muteAddress)
    }

    private static func volume(of device: AudioDeviceID) -> Double? {
        guard AudioProperty.canSet(volumeAddress, of: device), let level = AudioProperty.value(of: device, volumeAddress, initial: Float32(0)) else { return nil }
        return AudioProperty.value(of: device, muteAddress, initial: UInt32(0)) == 1 ? 0 : Double(level)
    }

    private static func output(for device: AudioDeviceID) -> AudioOutput? {
        let streams: [AudioStreamID] = AudioProperty.list(of: device, AudioProperty.address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeOutput))
        guard !streams.isEmpty, AudioProperty.value(of: device, AudioProperty.address(kAudioDevicePropertyIsHidden), initial: UInt32(0)) != 1 else { return nil }
        guard let title = AudioProperty.text(of: device, kAudioObjectPropertyName) else { return nil }
        let transport = AudioProperty.value(of: device, AudioProperty.address(kAudioDevicePropertyTransportType), initial: UInt32(0))
        return AudioOutput(
            id: device, name: title, symbol: symbol(for: transport, name: title), isBuiltIn: transport == kAudioDeviceTransportTypeBuiltIn,
            address: AudioProperty.text(of: device, kAudioDevicePropertyDeviceUID).flatMap(HeadphoneBattery.address)
        )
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

    private static let volumeAddress = AudioProperty.address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, scope: kAudioObjectPropertyScopeOutput)
    private static let muteAddress = AudioProperty.address(kAudioDevicePropertyMute, scope: kAudioObjectPropertyScopeOutput)
}
