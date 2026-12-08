import AVFoundation
import FluidAudio
import Foundation

/// Nemotron Speech Streaming EN 0.6B via FluidAudio. Streams partial text; English only.
public actor NemotronEngine: StreamingTranscriptionEngine {
    public let id: EngineID = .nemotronStreaming
    private let chunkSize: NemotronChunkSize
    private var manager: StreamingNemotronAsrManager?
    private var loaded = false

    // Stream bookkeeping
    private var streamStart: Date?
    private var streamedSamples = 0

    /// `chunkSize`: 560 ms gives the snappiest live text; 2240 ms has the best throughput.
    public static let defaultChunkSize: NemotronChunkSize = .ms560

    public init(chunkSize: NemotronChunkSize = NemotronEngine.defaultChunkSize) {
        self.chunkSize = chunkSize
    }

    public var isLoaded: Bool { loaded }

    public func load(progress: (@Sendable (Double) -> Void)?) async throws {
        guard !loaded else { return }
        let manager = StreamingNemotronAsrManager(requestedChunkSize: chunkSize)
        try await manager.loadModels(progressHandler: { p in progress?(p.fractionCompleted) })
        self.manager = manager
        loaded = true
    }

    public func transcribe(_ samples: [Float]) async throws -> TranscriptionResult {
        try await beginStream(onPartial: { _ in })
        try await append(samples)
        return try await endStream()
    }

    public func beginStream(onPartial: @escaping @Sendable (String) -> Void) async throws {
        guard let manager else { throw TalkeyEngineError.notLoaded(id) }
        await manager.reset()
        await manager.setPartialCallback(onPartial)
        streamStart = Date()
        streamedSamples = 0
    }

    public func append(_ samples: [Float]) async throws {
        guard let manager else { throw TalkeyEngineError.notLoaded(id) }
        guard streamStart != nil else { throw TalkeyEngineError.streamNotStarted }
        guard !samples.isEmpty, let buffer = PCM.buffer(from: samples) else { return }
        streamedSamples += samples.count
        _ = try await manager.process(audioBuffer: buffer)
    }

    public func endStream() async throws -> TranscriptionResult {
        guard let manager else { throw TalkeyEngineError.notLoaded(id) }
        guard let start = streamStart else { throw TalkeyEngineError.streamNotStarted }
        let text = try await manager.finish()
        streamStart = nil
        return TranscriptionResult(
            text: text.trimmingCharacters(in: .whitespacesAndNewlines),
            audioDuration: Double(streamedSamples) / talkeySampleRate,
            processingTime: Date().timeIntervalSince(start)
        )
    }
}
