import AudioCommon
import FluidAudio
import Foundation

/// What the Models page shows for each engine, and where its files live on disk.
public struct EngineInfo: Sendable {
    public let summary: String
    public let languages: String
    public let downloadSize: String
    /// 0...1, for the accuracy and speed bars.
    public let accuracy: Double
    public let speed: Double
    public let recommended: Bool
}

extension EngineID {
    public var info: EngineInfo {
        switch self {
        case .parakeetV3:
            EngineInfo(
                summary: "Fast and accurate. The best default for English and European languages.",
                languages: "25 languages", downloadSize: "~480 MB", accuracy: 0.9, speed: 1.0, recommended: true)
        case .nemotronStreaming:
            EngineInfo(
                summary: "Shows your words live while you talk. English only.",
                languages: "English", downloadSize: "~600 MB", accuracy: 0.88, speed: 0.85, recommended: false)
        case .qwen3ASR:
            EngineInfo(
                summary: "Widest language coverage, including Chinese, Hindi and Japanese. Slower.",
                languages: "30 languages", downloadSize: "~700 MB", accuracy: 0.85, speed: 0.5, recommended: false)
        case .omnilingual:
            EngineInfo(
                summary: "Hindi, Tamil and other Indian languages, kept in the right script. Small and fast.",
                languages: "13 Indian languages", downloadSize: "~200 MB", accuracy: 0.8, speed: 0.95, recommended: false)
        }
    }

    /// Languages Qwen3-ASR accepts as a hint. nil means auto-detect.
    public static let qwenLanguages = [
        "English", "Chinese", "Cantonese", "Hindi", "Japanese", "Korean", "Spanish", "French", "German",
        "Italian", "Portuguese", "Russian", "Arabic", "Turkish", "Vietnamese", "Thai", "Indonesian", "Malay",
        "Dutch", "Polish", "Swedish", "Danish", "Finnish", "Czech", "Greek", "Hungarian", "Romanian",
        "Persian", "Filipino", "Macedonian",
    ]

    /// Where this engine's model files are cached.
    public var cacheDirectories: [URL] {
        switch self {
        case .parakeetV3:
            return [AsrModels.defaultCacheDirectory(for: .v3)]
        case .nemotronStreaming:
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("FluidAudio/Models", isDirectory: true)
            return [base.appendingPathComponent(NemotronEngine.defaultChunkSize.repo.folderName, isDirectory: true)]
        case .qwen3ASR:
            return (try? HuggingFaceDownloader.getCacheDirectory(for: Qwen3Engine.defaultModelId)).map { [$0] } ?? []
        case .omnilingual:
            return (try? HuggingFaceDownloader.getCacheDirectory(for: OmnilingualEngine.defaultModelId)).map { [$0] } ?? []
        }
    }

    public var isDownloaded: Bool {
        cacheDirectories.contains { dir in
            let items = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
            return !items.isEmpty
        }
    }

    /// Bytes on disk, or 0 if not downloaded.
    public var bytesOnDisk: Int64 {
        cacheDirectories.reduce(0) { total, dir in
            guard let walker = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.fileSizeKey])
            else { return total }
            var sum: Int64 = 0
            for case let url as URL in walker {
                sum += Int64((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
            }
            return total + sum
        }
    }

    public func deleteFiles() throws {
        for dir in cacheDirectories where FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.removeItem(at: dir)
        }
    }
}
