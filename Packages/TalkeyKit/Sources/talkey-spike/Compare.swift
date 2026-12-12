import ArgumentParser
import Foundation
import OmnilingualASR
import Qwen3ASR
import TalkeyCore

// MARK: - compare

/// Scores candidate models that are not app engines yet (Omnilingual ASR) against Qwen3-ASR.
struct Compare: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Score candidate models (Omnilingual ASR, Qwen3-ASR) on a folder of audio + .txt pairs, with WER and CER."
    )

    enum Candidate: String, ExpressibleByArgument, CaseIterable {
        case qwen3
        case omni300m = "omni-300m"
        case omni300m8 = "omni-300m-8bit"
        case omni1b = "omni-1b"
        case omni1b8 = "omni-1b-8bit"
        /// Omnilingual 300M with decoding limited to Devanagari (Hindi, Marathi), with or without Latin.
        case omni300mDeva = "omni-300m-deva"
        case omni300mDevaLatin = "omni-300m-deva-latin"
    }

    @Option(name: .shortAndLong, help: "Model: qwen3, omni-300m, omni-300m-8bit, omni-1b, omni-1b-8bit, omni-300m-deva, omni-300m-deva-latin. Repeatable.")
    var model: [Candidate] = [.qwen3, .omni300m, .omni1b]
    @Option(help: "Language hint for Qwen3-ASR, e.g. Hindi. Default: auto-detect.") var qwenLanguage: String?
    @Option(help: "Use at most this many clips.") var limit: Int?
    @Argument(help: "Folder with NAME.wav and NAME.txt pairs.") var dir: String
    @Option(help: "Markdown report path.") var out = "spike-results/compare.md"

    func run() async throws {
        let folder = URL(fileURLWithPath: dir)
        var items = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension.lowercased() == "wav" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { url -> (name: String, samples: [Float], reference: String)? in
                let ref = url.deletingPathExtension().appendingPathExtension("txt")
                guard let text = try? String(contentsOf: ref, encoding: .utf8),
                      let samples = try? PCM.load(url) else { return nil }
                return (url.deletingPathExtension().lastPathComponent, samples, text)
            }
        // Omnilingual refuses input over 40 s; drop those clips for every model so scores stay comparable.
        let skipped = items.filter { Double($0.samples.count) / talkeySampleRate > 40 }.map(\.name)
        if !skipped.isEmpty { print("Skipping clips over 40 s: \(skipped.joined(separator: ", "))") }
        items.removeAll { skipped.contains($0.name) }
        if let limit { items = Array(items.prefix(limit)) }
        guard !items.isEmpty else { throw ValidationError("No .wav + .txt pairs in \(dir).") }
        let totalAudio = items.reduce(0.0) { $0 + Double($1.samples.count) / talkeySampleRate }

        var report = "# Model comparison: \(folder.lastPathComponent)\n\n"
        report += String(format: "%d clips, %.0f s of audio. WER and CER are means over clips.\n\n", items.count, totalAudio)
        report += "| Model | Mean WER | Mean CER | RTFx | Load time |\n|---|---|---|---|---|\n"
        var details = ""

        for candidate in model {
            print("Loading \(candidate.rawValue)...")
            let loadStart = Date()
            let transcribe = try await Self.load(candidate, qwenLanguage: qwenLanguage)
            let loadTime = Date().timeIntervalSince(loadStart)
            print(String(format: "  ready in %.1fs", loadTime))

            var wers: [Double] = [], cers: [Double] = []
            var compute = 0.0
            details += "\n## \(candidate.rawValue)\n\n| Clip | WER | CER | Transcript |\n|---|---|---|---|\n"
            for item in items {
                let start = Date()
                let text = try transcribe(item.samples).trimmingCharacters(in: .whitespacesAndNewlines)
                compute += Date().timeIntervalSince(start)
                let wer = WordErrorRate.compute(reference: item.reference, hypothesis: text)
                let cer = CharErrorRate.compute(reference: item.reference, hypothesis: text)
                wers.append(wer)
                cers.append(cer)
                print("[\(candidate.rawValue)] \(item.name)  WER \(Fmt.pct(wer))  CER \(Fmt.pct(cer))")
                details += "| \(item.name) | \(Fmt.pct(wer)) | \(Fmt.pct(cer)) | \(text.replacingOccurrences(of: "|", with: "/")) |\n"
            }
            let mean = { (v: [Double]) in v.reduce(0, +) / Double(v.count) }
            report += "| \(candidate.rawValue) | \(Fmt.pct(mean(wers))) | \(Fmt.pct(mean(cers))) | "
            report += "\(Fmt.x(compute > 0 ? totalAudio / compute : 0)) | " + String(format: "%.1f s |\n", loadTime)
        }

        report += details
        let outURL = URL(fileURLWithPath: out)
        try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try report.write(to: outURL, atomically: true, encoding: .utf8)
        print("\nWrote \(out)")
    }

    static func load(_ c: Candidate, qwenLanguage: String?) async throws -> ([Float]) throws -> String {
        let rate = Int(talkeySampleRate)
        switch c {
        case .qwen3:
            let m = try await Qwen3ASRModel.fromPretrained(modelId: Qwen3Engine.defaultModelId)
            return { m.transcribe(audio: $0, sampleRate: rate, language: qwenLanguage) }
        case .omni300m, .omni300m8, .omni1b, .omni1b8:
            let variant: OmnilingualMLXConfig.Variant = (c == .omni1b || c == .omni1b8) ? .b1 : .m300
            let bits = (c == .omni300m8 || c == .omni1b8) ? 8 : 4
            let m = try await OmnilingualASRMLXModel.fromPretrained(variant: variant, bits: bits)
            try m.warmUp()
            return { try m.transcribeAudio($0, sampleRate: rate) }
        case .omni300mDeva, .omni300mDevaLatin:
            let modelId = OmnilingualMLXConfig.defaultModelId(variant: .m300, bits: 4)
            let m = try await OmnilingualASRMLXModel.fromPretrained(variant: .m300, bits: 4)
            let scripts = c == .omni300mDeva ? Scripts.devanagari : Scripts.devanagari + Scripts.latin
            let masked = try ScriptMaskedOmnilingual(model: m, modelId: modelId, scripts: scripts)
            print("  script mask: \(masked.allowedCount) of \(masked.vocabularySize) pieces allowed")
            return { try masked.transcribe($0) }
        }
    }
}

/// Character error rate over normalized text with spaces removed. Fairer than WER for
/// agglutinative languages such as Tamil, where one wrong suffix fails a whole long word.
enum CharErrorRate {
    static func compute(reference: String, hypothesis: String) -> Double {
        let ref = Array(WordErrorRate.normalize(reference).joined().unicodeScalars)
        let hyp = Array(WordErrorRate.normalize(hypothesis).joined().unicodeScalars)
        if ref.isEmpty { return hyp.isEmpty ? 0 : 1 }
        var previous = Array(0...hyp.count)
        var current = [Int](repeating: 0, count: hyp.count + 1)
        for i in 1...ref.count {
            current[0] = i
            for j in stride(from: 1, through: hyp.count, by: 1) {
                let cost = ref[i - 1] == hyp[j - 1] ? 0 : 1
                current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
            }
            swap(&previous, &current)
        }
        return Double(previous[hyp.count]) / Double(ref.count)
    }
}
