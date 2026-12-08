import AudioToolbox
import CoreAudio
import Foundation

/// A Core Audio device, for the microphone and output pickers.
public struct AudioDevice: Identifiable, Hashable, Sendable {
    public let id: AudioDeviceID
    /// Stable across reboots; what we store in settings.
    public let uid: String
    public let name: String
}

public enum AudioDevices {
    public static func inputs() -> [AudioDevice] { devices(scope: kAudioObjectPropertyScopeInput) }
    public static func outputs() -> [AudioDevice] { devices(scope: kAudioObjectPropertyScopeOutput) }

    public static func device(uid: String, input: Bool) -> AudioDevice? {
        (input ? inputs() : outputs()).first { $0.uid == uid }
    }

    public static var defaultOutputID: AudioDeviceID? {
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &id)
        return status == noErr && id != 0 ? id : nil
    }

    private static func devices(scope: AudioObjectPropertyScope) -> [AudioDevice] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size) == noErr
        else { return [] }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &ids) == noErr
        else { return [] }

        return ids.compactMap { id in
            guard channelCount(id, scope: scope) > 0,
                let uid = string(id, kAudioDevicePropertyDeviceUID),
                let name = string(id, kAudioObjectPropertyName)
            else { return nil }
            return AudioDevice(id: id, uid: uid, name: name)
        }
    }

    private static func channelCount(_ id: AudioDeviceID, scope: AudioObjectPropertyScope) -> Int {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration, mScope: scope,
            mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr, size > 0 else { return 0 }
        let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, raw) == noErr else { return 0 }
        let list = UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self))
        return list.reduce(0) { $0 + Int($1.mNumberChannels) }
    }

    private static func string(_ id: AudioDeviceID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr, let value else { return nil }
        return value.takeRetainedValue() as String
    }
}

/// Lowers or mutes the system output while recording, then puts it back.
public final class AudioDucker: @unchecked Sendable {
    // @unchecked: used only from the main actor in the app.
    public enum Mode: String, CaseIterable, Sendable, Codable {
        case off, lower, mute
        public var displayName: String {
            switch self {
            case .off: "Off"
            case .lower: "Lower volume"
            case .mute: "Mute"
            }
        }
    }

    private var saved: (device: AudioDeviceID, volume: Float32)?

    public init() {}

    public func duck(_ mode: Mode) {
        guard mode != .off, saved == nil, let device = AudioDevices.defaultOutputID,
            let volume = Self.volume(device)
        else { return }
        saved = (device, volume)
        Self.setVolume(device, mode == .mute ? 0 : volume * 0.2)
    }

    public func restore() {
        guard let saved else { return }
        Self.setVolume(saved.device, saved.volume)
        self.saved = nil
    }

    private static var volumeAddress: AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
    }

    private static func volume(_ device: AudioDeviceID) -> Float32? {
        var address = volumeAddress
        guard AudioObjectHasProperty(device, &address) else { return nil }
        var volume = Float32(0)
        var size = UInt32(MemoryLayout<Float32>.size)
        return AudioObjectGetPropertyData(device, &address, 0, nil, &size, &volume) == noErr ? volume : nil
    }

    private static func setVolume(_ device: AudioDeviceID, _ value: Float32) {
        var address = volumeAddress
        var volume = value
        AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &volume)
    }
}
