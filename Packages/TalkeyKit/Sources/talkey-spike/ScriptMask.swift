import AudioCommon
import Foundation
import MLX
import OmnilingualASR

/// Omnilingual CTC decoding restricted to the scripts of one language.
///
/// The CTC models take no language hint, so Hindi audio can come out partly in Urdu script.
/// Per frame, the unmasked argmax still decides whether to emit (blank or not), so a frame the model
/// heard as speech is never silenced. When it emits, the piece is the best one inside the allowed
/// scripts (plus digits and punctuation). Masking blank along with the pieces deleted whole words
/// whenever the model had written the entire clip in another script.
struct ScriptMaskedOmnilingual {
    let model: OmnilingualASRMLXModel
    let pieces: SentencePieceModel
    let bias: MLXArray  // [V], 0 for allowed non-blank pieces, -1e9 for the rest (blank and specials too)

    static let specialIds: Set<Int> = [0, 1, 2, 3]  // bos, pad (= CTC blank), eos, unk

    init(model: OmnilingualASRMLXModel, modelId: String, scripts: [ClosedRange<UInt32>]) throws {
        self.model = model
        let dir = try HuggingFaceDownloader.getCacheDirectory(for: modelId)
        let pieces = try SentencePieceModel(contentsOf: dir.appendingPathComponent("tokenizer.model"))
        self.pieces = pieces

        let neutral = CharacterSet.decimalDigits.union(.punctuationCharacters).union(.symbols)
            .union(.whitespaces).union(CharacterSet(charactersIn: "\u{2581}\u{200C}\u{200D}"))
        var allowed = 0
        let values: [Float] = (0..<pieces.count).map { id in
            guard let piece = pieces[id] else { return -1e9 }
            if Self.specialIds.contains(id) || piece.isControlOrUnknown { return -1e9 }
            let ok = piece.text.unicodeScalars.allSatisfy { s in
                // Neutral marks only below U+0600, so Arabic-script digits and punctuation stay out.
                (s.value < 0x0600 && neutral.contains(s)) || neutral.contains(s) && s.value >= 0x2000
                    || scripts.contains { $0.contains(s.value) }
            }
            if ok { allowed += 1 }
            return ok ? 0 : -1e9
        }
        bias = MLXArray(values)
        print("  script mask: \(allowed) of \(pieces.count) pieces allowed")
    }

    func isSilent(_ id: Int) -> Bool {
        Self.specialIds.contains(id) || pieces[id]?.isControlOrUnknown ?? true
    }

    func transcribe(_ audio: [Float]) throws -> String {
        guard Double(audio.count) / 16_000 <= OmnilingualASRMLXModel.maxAudioSeconds else {
            throw ValidationError("Clip over 40 s")
        }
        guard !audio.isEmpty else { return "" }
        let normalized = Self.layerNormalize(audio)
        let input = MLXArray(normalized).reshaped([1, normalized.count, 1])
        let logits = model.ctcHead(model.encoder(model.frontend(input))).asType(.float32)
        let T = logits.shape[1]
        let original = logits.argMax(axis: -1).reshaped([T]).asArray(Int32.self).map(Int.init)
        let inScript = (logits + bias).argMax(axis: -1).reshaped([T]).asArray(Int32.self).map(Int.init)
        // Frames whose top pick is blank or any other special piece stay silent.
        let ids = zip(original, inScript).map { isSilent($0) ? $0 : $1 }

        var text = ""
        var previous = -1
        for id in ids where id != previous {
            previous = id
            guard !Self.specialIds.contains(id), let piece = pieces[id], !piece.isControlOrUnknown else { continue }
            text += piece.text
        }
        return text.replacingOccurrences(of: "\u{2581}", with: " ").trimmingCharacters(in: .whitespaces)
    }

    /// Same as speech-swift's internal `layerNormalize`: zero mean, unit (biased) variance.
    static func layerNormalize(_ s: [Float], eps: Float = 1e-5) -> [Float] {
        let n = Float(s.count)
        let mean = s.reduce(0, +) / n
        let variance = max(0, s.reduce(0) { $0 + $1 * $1 } / n - mean * mean)
        let inv = 1 / (variance + eps).squareRoot()
        return s.map { ($0 - mean) * inv }
    }

    struct ValidationError: Error, CustomStringConvertible {
        let description: String
        init(_ d: String) { description = d }
    }
}

enum Scripts {
    static let devanagari: [ClosedRange<UInt32>] = [0x0900...0x097F, 0xA8E0...0xA8FF]
    static let latin: [ClosedRange<UInt32>] = [0x0041...0x005A, 0x0061...0x007A]
}
