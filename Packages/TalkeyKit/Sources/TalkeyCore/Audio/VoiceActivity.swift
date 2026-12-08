import FluidAudio
import Foundation

/// Silero voice activity detection (FluidAudio). Trims silence around speech and spots
/// recordings with no speech at all, which ASR models tend to fill with made-up words.
public actor VoiceActivity {
    private var manager: VadManager?

    public init() {}

    public func load() async throws {
        guard manager == nil else { return }
        manager = try await VadManager()
    }

    /// Returns the samples from the first speech to the last (with a little padding),
    /// or nil if no speech was found. Returns the input unchanged if the model isn't loaded.
    public func trim(_ samples: [Float]) async -> [Float]? {
        guard let manager else { return samples }
        let config = VadSegmentationConfig(maxSpeechDuration: 3600, speechPadding: 0.25)
        guard let segments = try? await manager.segmentSpeech(samples, config: config) else { return samples }
        guard let first = segments.first, let last = segments.last else { return nil }
        let rate = Int(talkeySampleRate)
        let start = max(0, first.startSample(sampleRate: rate))
        let end = min(samples.count, Int(last.endTime * talkeySampleRate))
        guard end > start else { return nil }
        return Array(samples[start..<end])
    }
}
