import ArgumentParser
import Foundation
import TalkeyCore

extension EngineID: ExpressibleByArgument {}

@main
struct TalkeySpike: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "talkey-spike",
        abstract: "Compare Talkey's speech engines on files and the live microphone.",
        version: "0.1.0-beta.1",
        subcommands: [Transcribe.self, Mic.self, Record.self, Bench.self, Compare.self]
    )
}

struct EngineOptions: ParsableArguments {
    @Option(name: .shortAndLong, help: "Engine to run: parakeet, nemotron, qwen3 or omnilingual. Repeat for several. Default: all.")
    var engine: [EngineID] = []

    @Option(help: "Language hint for Qwen3-ASR, e.g. English, Chinese, Hindi. Default: auto-detect.")
    var qwenLanguage: String?

    @Option(help: "Script mask for Omnilingual, e.g. hindi, tamil, bengali; 'none' turns it off. Default: hindi.")
    var omniLanguage: String = "hindi"

    @Flag(help: "Let Omnilingual's script mask also allow Latin letters (English words).")
    var omniLatin = false

    var selected: [EngineID] { engine.isEmpty ? EngineID.allCases : engine }

    func makeEngine(_ id: EngineID) -> any TranscriptionEngine {
        EngineFactory.make(
            id, language: qwenLanguage, indicLanguage: IndicLanguage(rawValue: omniLanguage.lowercased()),
            allowLatin: omniLatin)
    }
}

// MARK: - transcribe

struct Transcribe: AsyncParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Transcribe audio files with each engine.")

    @OptionGroup var engines: EngineOptions
    @Argument(help: "Audio files (WAV, M4A, MP3, FLAC).") var files: [String]

    func run() async throws {
        let audio = try files.map { path in
            (name: (path as NSString).lastPathComponent, samples: try PCM.load(URL(fileURLWithPath: path)))
        }
        for id in engines.selected {
            let engine = try await Loader.load(engines.makeEngine(id))
            for file in audio {
                let result = try await engine.transcribe(file.samples)
                print("[\(id.rawValue)] \(file.name)  \(Fmt.speed(result))")
                print("  \(result.text)\n")
            }
        }
    }
}

// MARK: - mic

struct Mic: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Talk, press Return, and see each engine's transcript. Nemotron shows live text while you talk."
    )

    @OptionGroup var engines: EngineOptions
    @Option(help: "Folder to save the recording in, for later comparison.") var saveDir = "recordings"

    func run() async throws {
        guard await MicrophoneRecorder.requestAccess() else {
            throw ValidationError("Microphone access denied. Allow it for your terminal in System Settings > Privacy & Security > Microphone.")
        }

        var loaded: [EngineID: any TranscriptionEngine] = [:]
        for id in engines.selected {
            loaded[id] = try await Loader.load(engines.makeEngine(id))
        }
        let streaming = loaded[.nemotronStreaming] as? any StreamingTranscriptionEngine

        while true {
            print("\nPress Return to start talking (or type q then Return to quit).")
            if Console.readLine()?.lowercased() == "q" { break }

            let recorder = MicrophoneRecorder()
            let chunks = try recorder.start()
            print("Listening... press Return to stop.")

            var liveResult: TranscriptionResult?
            let feeder: Task<Void, Error>? = streaming.map { engine in
                Task {
                    try await engine.beginStream { partial in Console.overwrite("  live: \(partial)") }
                    for await chunk in chunks { try await engine.append(chunk) }
                }
            }
            await Console.waitForReturn()
            let releaseTime = Date()
            let samples = recorder.stop()

            if let feeder, let streaming {
                try await feeder.value
                liveResult = try await streaming.endStream()
                let lag = Date().timeIntervalSince(releaseTime)
                print("\n[nemotron] final \(String(format: "%.0f ms", lag * 1000)) after release")
                print("  \(liveResult?.text ?? "")")
            }

            for id in engines.selected where id != .nemotronStreaming {
                guard let engine = loaded[id] else { continue }
                let result = try await engine.transcribe(samples)
                print("[\(id.rawValue)] \(Fmt.speed(result))")
                print("  \(result.text)")
            }

            let url = try Recordings.save(samples, in: saveDir)
            print("Saved \(url.path)")
        }
    }
}

// MARK: - record

struct Record: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Record yourself reading prompts. Saves WAV + reference .txt pairs for `bench`."
    )

    @Option(help: "Folder for the recordings.") var dir = "recordings/spike"
    @Option(help: "Text file with one prompt per line. Default: Talkey's built-in dictation prompts.")
    var prompts: String?

    func run() async throws {
        guard await MicrophoneRecorder.requestAccess() else {
            throw ValidationError("Microphone access denied.")
        }
        let lines: [String]
        if let prompts {
            lines = try String(contentsOfFile: prompts, encoding: .utf8)
                .split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        } else {
            lines = SpikePrompts.default
        }
        let folder = URL(fileURLWithPath: dir)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        for (i, line) in lines.enumerated() {
            let name = String(format: "%02d", i + 1)
            print("\n[\(i + 1)/\(lines.count)] Read this naturally, the way you'd dictate it:\n\n  \(line)\n")
            print("Press Return to start (s then Return to skip).")
            if Console.readLine()?.lowercased() == "s" { continue }
            let recorder = MicrophoneRecorder()
            _ = try recorder.start()
            print("Recording... press Return when done.")
            await Console.waitForReturn()
            let samples = recorder.stop()
            try PCM.writeWAV(samples, to: folder.appendingPathComponent("\(name).wav"))
            try line.write(to: folder.appendingPathComponent("\(name).txt"), atomically: true, encoding: .utf8)
            print(String(format: "Saved %@.wav (%.1fs)", name, Double(samples.count) / talkeySampleRate))
        }
        print("\nDone. Run: talkey-spike bench \(dir)")
    }
}

// MARK: - bench

struct Bench: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Score each engine on a folder of audio files with matching .txt references."
    )

    @OptionGroup var engines: EngineOptions
    @Argument(help: "Folder with NAME.wav (or .m4a etc.) and NAME.txt pairs.") var dir: String
    @Option(help: "Markdown report path.") var out = "spike-results/results.md"

    func run() async throws {
        let folder = URL(fileURLWithPath: dir)
        let audioExts: Set<String> = ["wav", "m4a", "mp3", "flac", "aiff", "caf"]
        let items = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { audioExts.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { url -> (name: String, samples: [Float], reference: String)? in
                let ref = url.deletingPathExtension().appendingPathExtension("txt")
                guard let text = try? String(contentsOf: ref, encoding: .utf8) else {
                    print("Skipping \(url.lastPathComponent): no \(ref.lastPathComponent)")
                    return nil
                }
                guard let samples = try? PCM.load(url) else { return nil }
                return (url.deletingPathExtension().lastPathComponent, samples, text)
            }
        guard !items.isEmpty else { throw ValidationError("No audio + .txt pairs in \(dir).") }

        var report = "# Talkey engine spike\n\n"
        report += "\(items.count) recordings, \(ProcessInfo.processInfo.hostName), "
        report += "\(ProcessInfo.processInfo.operatingSystemVersionString)\n\n"
        var summary: [(EngineID, Double, Double, Double, TimeInterval)] = []
        var details = ""

        for id in engines.selected {
            let loadStart = Date()
            let engine = try await Loader.load(engines.makeEngine(id))
            let loadTime = Date().timeIntervalSince(loadStart)

            var wers: [Double] = []
            var audio = 0.0, compute = 0.0
            details += "\n## \(id.displayName)\n\n| File | WER | RTFx | Transcript |\n|---|---|---|---|\n"
            for item in items {
                let result = try await engine.transcribe(item.samples)
                let wer = WordErrorRate.compute(reference: item.reference, hypothesis: result.text)
                wers.append(wer)
                audio += result.audioDuration
                compute += result.processingTime
                print("[\(id.rawValue)] \(item.name)  WER \(Fmt.pct(wer))  \(Fmt.speed(result))")
                details += "| \(item.name) | \(Fmt.pct(wer)) | \(Fmt.x(result.rtfx)) | \(result.text.replacingOccurrences(of: "|", with: "/")) |\n"
            }
            let meanWER = wers.reduce(0, +) / Double(wers.count)
            let avgLatency = compute / Double(items.count)
            summary.append((id, meanWER, compute > 0 ? audio / compute : 0, avgLatency, loadTime))
        }

        report += "| Engine | Mean WER | RTFx | Avg time per clip | Load time |\n|---|---|---|---|---|\n"
        for row in summary {
            report += "| \(row.0.displayName) | \(Fmt.pct(row.1)) | \(Fmt.x(row.2)) | "
            report += String(format: "%.0f ms | %.1f s |\n", row.3 * 1000, row.4)
        }
        report += details

        let outURL = URL(fileURLWithPath: out)
        try FileManager.default.createDirectory(
            at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try report.write(to: outURL, atomically: true, encoding: .utf8)
        print("\nWrote \(out)")
    }
}

// MARK: - Helpers

enum Loader {
    static func load(_ engine: any TranscriptionEngine) async throws -> any TranscriptionEngine {
        let id = await engine.id
        print("Loading \(id.displayName)...")
        let start = Date()
        try await engine.load { fraction in
            Console.overwrite(String(format: "  downloading %3.0f%%", fraction * 100))
        }
        print(String(format: "\r  ready in %.1fs                ", Date().timeIntervalSince(start)))
        return engine
    }
}

enum Recordings {
    static func save(_ samples: [Float], in dir: String) throws -> URL {
        let folder = URL(fileURLWithPath: dir)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let url = folder.appendingPathComponent("mic-\(stamp).wav")
        try PCM.writeWAV(samples, to: url)
        return url
    }
}

enum Fmt {
    static func pct(_ v: Double) -> String { String(format: "%.1f%%", v * 100) }
    static func x(_ v: Double) -> String { String(format: "%.0fx", v) }
    static func speed(_ r: TranscriptionResult) -> String {
        String(format: "%.1fs audio in %.0f ms (%@ real time)", r.audioDuration, r.processingTime * 1000, x(r.rtfx))
    }
}

enum Console {
    static func readLine() -> String? { Swift.readLine(strippingNewline: true) }

    /// Waits for Return without blocking the Swift concurrency pool.
    static func waitForReturn() async {
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            Thread.detachNewThread {
                _ = Swift.readLine()
                c.resume()
            }
        }
    }

    static func overwrite(_ line: String) {
        FileHandle.standardOutput.write(Data("\r\u{1B}[2K\(line)".utf8))
    }
}

enum SpikePrompts {
    /// Dictation-style lines with names, numbers, punctuation and jargon, the things that trip engines up.
    static let `default` = [
        "Hey Priya, can we move tomorrow's standup to ten thirty? I have a dentist appointment at nine.",
        "The build failed again because Xcode couldn't find the FluidAudio package. Can you check the Package.resolved file?",
        "Remind me to pick up milk, eggs, and a loaf of sourdough on the way home.",
        "Our Q3 revenue was up twelve percent, but churn went from two point one to three point four percent.",
        "I think the new Liquid Glass design looks great on macOS, but the sidebar feels a bit too transparent.",
        "Please send the signed contract to legal by Friday, December fifth, and copy Mitesh on the email.",
        "Let's try Parakeet, Nemotron, and Qwen three ASR, then pick whichever one is fastest and most accurate.",
        "So, um, I was thinking we could, you know, maybe ship the beta next week instead.",
        "The API returns a four oh four when the user ID is missing, so add a guard clause before the request.",
        "Thanks for dinner last night! The paneer tikka was amazing, and we should definitely do it again soon.",
    ]
}
