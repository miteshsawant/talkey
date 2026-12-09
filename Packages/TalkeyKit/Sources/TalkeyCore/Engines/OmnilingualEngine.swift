import Foundation
import OmnilingualASR

/// Indian languages Omnilingual ASR is offered for. Each one limits decoding to its own script.
public enum IndicLanguage: String, CaseIterable, Sendable, Codable {
    case hindi, marathi, nepali, bengali, assamese, punjabi, gujarati, odia, tamil, telugu, kannada, malayalam, urdu

    public var displayName: String {
        switch self {
        case .hindi: "Hindi"
        case .marathi: "Marathi"
        case .nepali: "Nepali"
        case .bengali: "Bengali"
        case .assamese: "Assamese"
        case .punjabi: "Punjabi (Gurmukhi)"
        case .gujarati: "Gujarati"
        case .odia: "Odia"
        case .tamil: "Tamil"
        case .telugu: "Telugu"
        case .kannada: "Kannada"
        case .malayalam: "Malayalam"
        case .urdu: "Urdu"
        }
    }

    /// The script the language is written in, for the decoding mask.
    public var scripts: [ClosedRange<UInt32>] {
        switch self {
        case .hindi, .marathi, .nepali: Scripts.devanagari
        case .bengali, .assamese: Scripts.bengali
        case .punjabi: Scripts.gurmukhi
        case .gujarati: Scripts.gujarati
        case .odia: Scripts.odia
        case .tamil: Scripts.tamil
        case .telugu: Scripts.telugu
        case .kannada: Scripts.kannada
        case .malayalam: Scripts.malayalam
        case .urdu: Scripts.urdu
        }
    }
}

public enum OmnilingualEngineError: Error, LocalizedError {
    case clipTooLong

    public var errorDescription: String? {
        switch self {
        case .clipTooLong: "Omnilingual ASR takes at most 40 seconds of audio at a time."
        }
    }
}

/// Omnilingual ASR CTC 300M (Meta, 4-bit MLX) via speech-swift, for Indian languages.
///
/// The model takes no language hint, so with a language set its output is limited to that
/// language's script (see `ScriptMaskedOmnilingual`). It refuses clips over 40 s, so longer
/// dictation is split at quiet points and transcribed piece by piece.
public actor OmnilingualEngine: TranscriptionEngine {
    public let id: EngineID = .omnilingual
    /// nil: no script mask, the model writes whatever script it picks.
    public let language: IndicLanguage?
    /// Also allow Latin letters, for English words said in the middle of the language.
    public let allowLatin: Bool

    private var model: OmnilingualASRMLXModel?
    private var masked: ScriptMaskedOmnilingual?

    public static let variant: OmnilingualMLXConfig.Variant = .m300
    public static let bits = 4
    public static var defaultModelId: String { OmnilingualMLXConfig.defaultModelId(variant: variant, bits: bits) }
    /// Chunk length for long dictation, under the model's 40 s limit.
    static let maxChunkSeconds: Double = 30
    static let minChunkSeconds: Double = 20

    public init(language: IndicLanguage? = .hindi, allowLatin: Bool = false) {
        self.language = language
        self.allowLatin = allowLatin
    }

    public var isLoaded: Bool { model != nil }

    public func load(progress: (@Sendable (Double) -> Void)?) async throws {
        guard model == nil else { return }
        let model = try await OmnilingualASRMLXModel.fromPretrained(
            variant: Self.variant, bits: Self.bits,
            progressHandler: { fraction, _ in progress?(fraction) }
        )
        if let language {
            let scripts = language.scripts + (allowLatin ? Scripts.latin : [])
            masked = try ScriptMaskedOmnilingual(model: model, modelId: Self.defaultModelId, scripts: scripts)
        }
        self.model = model
    }

    public func transcribe(_ samples: [Float]) async throws -> TranscriptionResult {
        guard let model else { throw TalkeyEngineError.notLoaded(id) }
        let start = Date()
        let rate = talkeySampleRate
        let chunks = AudioChunker.split(
            samples, maxLength: Int(Self.maxChunkSeconds * rate), minLength: Int(Self.minChunkSeconds * rate))
        var parts: [String] = []
        for chunk in chunks {
            let text = try masked?.transcribe(chunk)
                ?? model.transcribe(audio: chunk, sampleRate: Int(rate), language: nil)
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { parts.append(trimmed) }
        }
        return TranscriptionResult(
            text: parts.joined(separator: " "),
            audioDuration: Double(samples.count) / rate,
            processingTime: Date().timeIntervalSince(start)
        )
    }
}
