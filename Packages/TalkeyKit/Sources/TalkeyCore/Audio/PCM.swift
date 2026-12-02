import AVFoundation
import FluidAudio
import Foundation

/// Helpers for 16 kHz mono Float32 audio, the format every engine takes.
public enum PCM {
    public static let format = AVAudioFormat(
        commonFormat: .pcmFormatFloat32, sampleRate: talkeySampleRate, channels: 1, interleaved: false
    )!

    /// Wraps samples in an AVAudioPCMBuffer at 16 kHz mono.
    public static func buffer(from samples: [Float]) -> AVAudioPCMBuffer? {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))
        else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { src in
            buffer.floatChannelData![0].update(from: src.baseAddress!, count: samples.count)
        }
        return buffer
    }

    /// Reads any audio file (WAV, M4A, MP3, FLAC...) and converts it to 16 kHz mono.
    public static func load(_ url: URL) throws -> [Float] {
        try AudioConverter().resampleAudioFile(url)
    }

    /// Writes 16 kHz mono samples to a 16-bit WAV file.
    public static func writeWAV(_ samples: [Float], to url: URL) throws {
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: talkeySampleRate,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
        ]
        let file = try AVAudioFile(
            forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
        if let buffer = buffer(from: samples) {
            try file.write(from: buffer)
        }
    }
}
