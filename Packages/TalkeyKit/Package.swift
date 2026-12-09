// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TalkeyKit",
    platforms: [.macOS("26.0")],
    products: [
        .library(name: "TalkeyCore", targets: ["TalkeyCore"]),
        .executable(name: "talkey-spike", targets: ["TalkeySpike"]),
    ],
    dependencies: [
        // Parakeet TDT v3 and Nemotron Streaming on Core ML / Neural Engine.
        .package(url: "https://github.com/FluidInference/FluidAudio", exact: "0.18.5"),
        // Qwen3-ASR and Omnilingual ASR on MLX.
        .package(url: "https://github.com/soniqo/speech-swift", exact: "0.0.30"),
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0"),
        // Same version speech-swift resolves to; imported directly for Omnilingual's script mask.
        .package(url: "https://github.com/ml-explore/mlx-swift", exact: "0.31.6"),
    ],
    targets: [
        .target(
            name: "TalkeyCore",
            dependencies: [
                .product(name: "FluidAudio", package: "FluidAudio"),
                .product(name: "Qwen3ASR", package: "speech-swift"),
                .product(name: "OmnilingualASR", package: "speech-swift"),
                .product(name: "AudioCommon", package: "speech-swift"),
                .product(name: "MLX", package: "mlx-swift"),
            ],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "TalkeySpike",
            dependencies: [
                "TalkeyCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                // Candidate models under evaluation (Omnilingual 1B and 8-bit) are spike-only.
                .product(name: "OmnilingualASR", package: "speech-swift"),
                .product(name: "Qwen3ASR", package: "speech-swift"),
                .product(name: "AudioCommon", package: "speech-swift"),
                .product(name: "MLX", package: "mlx-swift"),
            ],
            path: "Sources/talkey-spike",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "TalkeyCoreTests",
            dependencies: ["TalkeyCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
