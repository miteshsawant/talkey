import AVFoundation
import AudioToolbox
import Foundation

/// Captures the default input device and delivers 16 kHz mono Float32 chunks.
///
/// Chunks arrive on an AsyncStream so engines can consume them as they come in.
public final class MicrophoneRecorder: @unchecked Sendable {
    // @unchecked: all mutable state is guarded by `lock`; AVAudioEngine's tap runs on its own thread.
    private let engine = AVAudioEngine()
    private let lock = NSLock()
    private var converter: AVAudioConverter?
    private var continuation: AsyncStream<[Float]>.Continuation?
    private var recorded: [Float] = []

    private let deviceUID: String?

    /// `deviceUID`: a Core Audio device UID, or nil for the system default input.
    public init(deviceUID: String? = nil) {
        self.deviceUID = deviceUID
    }

    /// Asks for microphone access if it has not been decided yet.
    public static func requestAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .audio)
        default: return false
        }
    }

    /// Starts recording. The returned stream yields 16 kHz mono chunks until `stop()`.
    public func start() throws -> AsyncStream<[Float]> {
        let input = engine.inputNode
        if let deviceUID, let device = AudioDevices.device(uid: deviceUID, input: true),
            let unit = input.audioUnit
        {
            var id = device.id
            AudioUnitSetProperty(
                unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &id,
                UInt32(MemoryLayout<AudioDeviceID>.size))
        }
        let inputFormat = input.outputFormat(forBus: 0)
        guard let converter = AVAudioConverter(from: inputFormat, to: PCM.format) else {
            throw RecorderError.unsupportedFormat(inputFormat.description)
        }

        let (stream, continuation) = AsyncStream<[Float]>.makeStream()
        lock.withLock {
            self.converter = converter
            self.continuation = continuation
            self.recorded = []
        }

        input.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { [weak self] buffer, _ in
            self?.handle(buffer)
        }
        engine.prepare()
        try engine.start()
        return stream
    }

    /// Stops recording and returns everything captured since `start()`.
    @discardableResult
    public func stop() -> [Float] {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        return lock.withLock {
            continuation?.finish()
            continuation = nil
            converter = nil
            return recorded
        }
    }

    private func handle(_ buffer: AVAudioPCMBuffer) {
        lock.lock()
        defer { lock.unlock() }
        guard let converter, let continuation else { return }

        let ratio = PCM.format.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 32
        guard let out = AVAudioPCMBuffer(pcmFormat: PCM.format, frameCapacity: capacity) else { return }

        var consumed = false
        var error: NSError?
        converter.convert(to: out, error: &error) { _, status in
            if consumed {
                status.pointee = .noDataNow
                return nil
            }
            consumed = true
            status.pointee = .haveData
            return buffer
        }
        guard error == nil, out.frameLength > 0, let data = out.floatChannelData else { return }

        let chunk = Array(UnsafeBufferPointer(start: data[0], count: Int(out.frameLength)))
        recorded.append(contentsOf: chunk)
        continuation.yield(chunk)
    }

    public enum RecorderError: Error, LocalizedError {
        case unsupportedFormat(String)
        public var errorDescription: String? {
            switch self {
            case .unsupportedFormat(let f): "Can't convert microphone format \(f) to 16 kHz mono."
            }
        }
    }
}
