import FluidAudio
import Foundation

/// Parakeet TDT 0.6B v3 via FluidAudio. Batch only; 25 European languages.
public actor ParakeetEngine: TranscriptionEngine {
    public let id: EngineID = .parakeetV3
    private var manager: AsrManager?

    public init() {}

    public var isLoaded: Bool { manager != nil }

    public func load(progress: (@Sendable (Double) -> Void)?) async throws {
        guard manager == nil else { return }
        let models = try await AsrModels.downloadAndLoad(
            version: .v3,
            progressHandler: { p in progress?(p.fractionCompleted) }
        )
        let manager = AsrManager(config: .default)
        try await manager.loadModels(models)
        self.manager = manager
    }

    public func transcribe(_ samples: [Float]) async throws -> TranscriptionResult {
        guard let manager else { throw TalkeyEngineError.notLoaded(id) }
        let start = Date()
        var state = TdtDecoderState.make(decoderLayers: await manager.decoderLayerCount)
        let result = try await manager.transcribe(samples, decoderState: &state)
        return TranscriptionResult(
            text: result.text,
            audioDuration: Double(samples.count) / talkeySampleRate,
            processingTime: Date().timeIntervalSince(start)
        )
    }
}
