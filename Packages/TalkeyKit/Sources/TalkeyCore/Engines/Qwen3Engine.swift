import Foundation
import Qwen3ASR

/// Qwen3-ASR 0.6B (4-bit MLX) via speech-swift. 30 languages plus Chinese dialects.
public actor Qwen3Engine: TranscriptionEngine {
    public let id: EngineID = .qwen3ASR
    private let modelId: String
    private var model: Qwen3ASRModel?

    /// `language`: optional hint such as "English" or "Chinese"; nil lets the model detect it.
    public var language: String?

    public static let defaultModelId = "aufklarer/Qwen3-ASR-0.6B-MLX-4bit"

    public init(modelId: String = Qwen3Engine.defaultModelId, language: String? = nil) {
        self.modelId = modelId
        self.language = language
    }

    public var isLoaded: Bool { model != nil }

    public func load(progress: (@Sendable (Double) -> Void)?) async throws {
        guard model == nil else { return }
        model = try await Qwen3ASRModel.fromPretrained(
            modelId: modelId,
            progressHandler: { fraction, _ in progress?(fraction) }
        )
    }

    public func transcribe(_ samples: [Float]) async throws -> TranscriptionResult {
        guard let model else { throw TalkeyEngineError.notLoaded(id) }
        let start = Date()
        let text = model.transcribe(audio: samples, sampleRate: Int(talkeySampleRate), language: language)
        return TranscriptionResult(
            text: text.trimmingCharacters(in: .whitespacesAndNewlines),
            audioDuration: Double(samples.count) / talkeySampleRate,
            processingTime: Date().timeIntervalSince(start)
        )
    }
}
