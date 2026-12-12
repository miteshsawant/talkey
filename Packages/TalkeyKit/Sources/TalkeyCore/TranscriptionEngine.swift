import Foundation

/// The on-device speech models Talkey can use.
public enum EngineID: String, CaseIterable, Sendable, Codable {
    case parakeetV3 = "parakeet"
    case nemotronStreaming = "nemotron"
    case qwen3ASR = "qwen3"
    case omnilingual = "omnilingual"

    public var displayName: String {
        switch self {
        case .parakeetV3: "Parakeet TDT v3"
        case .nemotronStreaming: "Nemotron Streaming (English)"
        case .qwen3ASR: "Qwen3-ASR 0.6B"
        case .omnilingual: "Omnilingual ASR 300M (Indian languages)"
        }
    }

    /// Whether the engine can emit live partial text while the user is still talking.
    public var supportsStreaming: Bool { self == .nemotronStreaming }
}

/// A finished transcription and how long it took.
public struct TranscriptionResult: Sendable {
    public let text: String
    /// Seconds of audio that were transcribed.
    public let audioDuration: TimeInterval
    /// Wall-clock seconds spent in the engine (excludes model loading).
    public let processingTime: TimeInterval

    public init(text: String, audioDuration: TimeInterval, processingTime: TimeInterval) {
        self.text = text
        self.audioDuration = audioDuration
        self.processingTime = processingTime
    }

    /// Real-time factor: seconds of audio per second of compute. Higher is faster.
    public var rtfx: Double { processingTime > 0 ? audioDuration / processingTime : 0 }
}

/// Every engine takes 16 kHz mono Float32 samples.
public let talkeySampleRate: Double = 16_000

/// Common interface for all speech-to-text engines.
public protocol TranscriptionEngine: Actor {
    var id: EngineID { get }
    var isLoaded: Bool { get }

    /// Downloads the model if needed and loads it. `progress` reports 0...1 for the download.
    func load(progress: (@Sendable (Double) -> Void)?) async throws

    /// Transcribes a complete utterance of 16 kHz mono samples.
    func transcribe(_ samples: [Float]) async throws -> TranscriptionResult
}

/// Engines that can show live text while audio is still arriving.
public protocol StreamingTranscriptionEngine: TranscriptionEngine {
    /// Starts a new utterance. `onPartial` receives the full transcript so far.
    func beginStream(onPartial: @escaping @Sendable (String) -> Void) async throws
    /// Feeds more 16 kHz mono samples.
    func append(_ samples: [Float]) async throws
    /// Flushes remaining audio and returns the final transcript.
    func endStream() async throws -> TranscriptionResult
}

public enum TalkeyEngineError: Error, LocalizedError {
    case notLoaded(EngineID)
    case streamNotStarted

    public var errorDescription: String? {
        switch self {
        case .notLoaded(let id): "\(id.displayName) is not loaded yet."
        case .streamNotStarted: "Call beginStream() before append() or endStream()."
        }
    }
}

public enum EngineFactory {
    /// `language`: Qwen3-ASR hint; nil auto-detects.
    /// `indicLanguage`, `allowLatin`: Omnilingual's script mask; a nil language turns the mask off.
    public static func make(
        _ id: EngineID, language: String? = nil, indicLanguage: IndicLanguage? = .hindi, allowLatin: Bool = false
    ) -> any TranscriptionEngine {
        switch id {
        case .parakeetV3: ParakeetEngine()
        case .nemotronStreaming: NemotronEngine()
        case .qwen3ASR: Qwen3Engine(language: language)
        case .omnilingual: OmnilingualEngine(language: indicLanguage, allowLatin: allowLatin)
        }
    }
}
