import AVFAudio
import CoreAudio
import IslandCore

/// Listens to what the other apps play, for the bars beside a song. Nothing is kept: a moment of sound becomes five numbers and is gone.
/// Everything here happens on a queue of its own, because CoreAudio may wait for the user's answer.
nonisolated final class SoundTap: @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.deniztemel.Lately.sound", qos: .userInitiated)
    /// CoreAudio waits for this one while it stops, so it cannot be the same.
    private let listening = DispatchQueue(label: "com.deniztemel.Lately.sound.listening", qos: .userInitiated)
    private var tap = AudioObjectID(kAudioObjectUnknown)
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var reader: AudioDeviceIOProcID?
    /// Heights and whether there was anything to hear, thirty times a second on the main thread.
    private let onStep: @MainActor @Sendable ([Double], Bool) -> Void

    init(onStep: @escaping @MainActor @Sendable ([Double], Bool) -> Void) { self.onStep = onStep }

    func start() { queue.async { self.begin() } }
    func stop() { queue.async { self.end() } }

    private func begin() {
        guard reader == nil else { return }
        // Not the sound of Holm itself.
        let own = Self.ownProcess().map { [$0] } ?? []
        let description = CATapDescription(monoGlobalTapButExcludeProcesses: own)
        description.isPrivate = true
        description.muteBehavior = .unmuted
        guard AudioHardwareCreateProcessTap(description, &tap) == noErr, let format = format(of: tap),
              format.mFormatFlags & kAudioFormatFlagIsFloat != 0, format.mBitsPerChannel == 32, format.mSampleRate > 0 else { return end() }
        let settings: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Holm",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            // Nobody else sees it, and it is gone when Holm quits.
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: description.uuid.uuidString, kAudioSubTapDriftCompensationKey: true]]
        ]
        guard AudioHardwareCreateAggregateDevice(settings as CFDictionary, &device) == noErr else { return end() }
        let bands = SoundBands(rate: format.mSampleRate)
        // One piece for every step of the bars. macOS would otherwise wake Holm and itself three times as often.
        AudioProperty.set(UInt32(bands.samplesPerStep), of: device, AudioProperty.address(kAudioDevicePropertyBufferFrameSize))
        let ear = Ear(bands: bands)
        let onStep = onStep
        let status = AudioDeviceCreateIOProcIDWithBlock(&reader, device, listening) { _, input, _, _, _ in
            guard let buffer = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input)).first, let data = buffer.mData else { return }
            let samples = UnsafeBufferPointer(start: data.assumingMemoryBound(to: Float.self), count: Int(buffer.mDataByteSize) / MemoryLayout<Float>.size)
            guard let heights = ear.bands.hear(samples, every: Int(max(buffer.mNumberChannels, 1))) else { return }
            let isSilent = ear.bands.isSilent
            DispatchQueue.main.async { onStep(heights, isSilent) }
        }
        guard status == noErr, AudioDeviceStart(device, reader) == noErr else { return end() }
    }

    /// Only the listening queue touches it.
    private final class Ear: @unchecked Sendable {
        var bands: SoundBands
        init(bands: SoundBands) { self.bands = bands }
    }

    private func end() {
        if let reader {
            AudioDeviceStop(device, reader)
            AudioDeviceDestroyIOProcID(device, reader)
        }
        reader = nil
        if device != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(device) }
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap) }
        device = AudioObjectID(kAudioObjectUnknown)
        tap = AudioObjectID(kAudioObjectUnknown)
    }

    private func format(of tap: AudioObjectID) -> AudioStreamBasicDescription? {
        var address = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyFormat, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var format = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        return AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &format) == noErr ? format : nil
    }

    private static func ownProcess() -> AudioObjectID? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain
        )
        var id = getpid(), process = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, UInt32(MemoryLayout<pid_t>.size), &id, &size, &process)
        return status == noErr && process != kAudioObjectUnknown ? process : nil
    }
}
