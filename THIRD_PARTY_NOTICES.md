# Third-party notices

Talkey is released under the [MIT License](LICENSE). It depends on the open source packages and downloads the speech models listed below. Each keeps its own license and copyright. This file lists them for attribution; it is not a substitute for the license texts in each project.

## Swift packages

These are the 41 packages pinned in `Packages/TalkeyKit/Package.resolved`, including transitive ones. Licenses were checked against the `LICENSE` file of each repository at the pinned revision (SwiftPM checkout of the URL shown), not from memory.

Direct dependencies of TalkeyKit: FluidAudio, speech-swift, swift-argument-parser (only for the `talkey-spike` command line tool). Everything else is pulled in transitively. Not every package is necessarily linked into the app binary; SwiftPM resolves the full graph.

| Package | Version | License |
|---|---|---|
| [async-http-client](https://github.com/swift-server/async-http-client) | 1.37.1 | Apache-2.0 |
| [compress-nio](https://github.com/adam-fowler/compress-nio) | 1.5.0 | Apache-2.0 |
| [eventsource](https://github.com/mattt/eventsource) | 1.6.1 | MIT |
| [fluidaudio](https://github.com/FluidInference/FluidAudio) | 0.18.5 | Apache-2.0 |
| [hummingbird](https://github.com/hummingbird-project/hummingbird) | 2.16.0 | Apache-2.0 |
| [hummingbird-websocket](https://github.com/hummingbird-project/hummingbird-websocket) | 2.6.0 | Apache-2.0 |
| [mlx-swift](https://github.com/ml-explore/mlx-swift) | 0.31.6 | MIT |
| [mlx-swift-lm](https://github.com/ml-explore/mlx-swift-lm) | 3.31.4 | MIT |
| [speech-swift](https://github.com/soniqo/speech-swift) | 0.0.30 | Apache-2.0 |
| [swift-algorithms](https://github.com/apple/swift-algorithms) | 1.2.1 | Apache-2.0 with Runtime Library Exception |
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) | 1.8.2 | Apache-2.0 with Runtime Library Exception |
| [swift-asn1](https://github.com/apple/swift-asn1) | 1.7.6 | Apache-2.0 |
| [swift-async-algorithms](https://github.com/apple/swift-async-algorithms) | 1.1.7 | Apache-2.0 with Runtime Library Exception |
| [swift-atomics](https://github.com/apple/swift-atomics) | 1.3.1 | Apache-2.0 with Runtime Library Exception |
| [swift-certificates](https://github.com/apple/swift-certificates) | 1.21.2 | Apache-2.0 |
| [swift-collections](https://github.com/apple/swift-collections) | 1.7.7 | Apache-2.0 with Runtime Library Exception |
| [swift-configuration](https://github.com/apple/swift-configuration) | 1.5.2 | Apache-2.0 |
| [swift-crypto](https://github.com/apple/swift-crypto) | 4.5.2 | Apache-2.0 |
| [swift-distributed-tracing](https://github.com/apple/swift-distributed-tracing) | 1.7.4 | Apache-2.0 |
| [swift-http-structured-headers](https://github.com/apple/swift-http-structured-headers) | 1.7.0 | Apache-2.0 |
| [swift-http-types](https://github.com/apple/swift-http-types) | 1.8.0 | Apache-2.0 |
| [swift-huggingface](https://github.com/huggingface/swift-huggingface) | 1.0.1 | Apache-2.0 |
| [swift-jinja](https://github.com/huggingface/swift-jinja) | 3.2.1 | Apache-2.0 |
| [swift-log](https://github.com/apple/swift-log) | 1.17.2 | Apache-2.0 |
| [swift-metrics](https://github.com/apple/swift-metrics) | 2.13.1 | Apache-2.0 |
| [swift-nio](https://github.com/apple/swift-nio) | 2.105.3 | Apache-2.0 |
| [swift-nio-extras](https://github.com/apple/swift-nio-extras) | 1.35.3 | Apache-2.0 |
| [swift-nio-http2](https://github.com/apple/swift-nio-http2) | 1.46.1 | Apache-2.0 |
| [swift-nio-ssl](https://github.com/apple/swift-nio-ssl) | 2.37.8 | Apache-2.0 |
| [swift-nio-transport-services](https://github.com/apple/swift-nio-transport-services) | 1.28.0 | Apache-2.0 |
| [swift-numerics](https://github.com/apple/swift-numerics) | 1.1.1 | Apache-2.0 with Runtime Library Exception |
| [swift-sdk](https://github.com/modelcontextprotocol/swift-sdk) | 0.12.1 | Apache-2.0 / MIT (transition, see note) |
| [swift-service-context](https://github.com/apple/swift-service-context) | 1.5.1 | Apache-2.0 |
| [swift-service-lifecycle](https://github.com/swift-server/swift-service-lifecycle) | 2.13.0 | Apache-2.0 |
| [swift-syntax](https://github.com/swiftlang/swift-syntax) | 603.0.2 | Apache-2.0 with Runtime Library Exception |
| [swift-system](https://github.com/apple/swift-system) | 1.9.0 | Apache-2.0 with Runtime Library Exception |
| [swift-transformers](https://github.com/huggingface/swift-transformers) | 1.4.0 | Apache-2.0 |
| [swift-websocket](https://github.com/hummingbird-project/swift-websocket) | 1.5.0 | Apache-2.0 |
| [whisperkit](https://github.com/argmaxinc/WhisperKit) | 1.1.1 | MIT |
| [xgrammar](https://github.com/mlc-ai/xgrammar) | 0.2.7 | Apache-2.0 |
| [yyjson](https://github.com/ibireme/yyjson) | 0.13.0 | MIT |

Copyright holders where the license file names one: WhisperKit (Copyright (c) 2024 argmax, inc.), mlx-swift (Copyright (c) 2023 ml-explore), mlx-swift-lm (Copyright (c) 2024 ml-explore), eventsource (Copyright 2025 Mattt), yyjson (Copyright (c) 2020 YaoYuan). The Swift packages from Apple and the Swift server community carry the standard Apache-2.0 notice; see each repository.

Notes:

- **swift-sdk** (modelcontextprotocol/swift-sdk): its LICENSE says the project is moving from MIT to Apache-2.0. New contributions are Apache-2.0, older contributions that have not been relicensed stay MIT, and documentation is CC-BY-4.0. It is pulled in only by speech-swift's command-line target (AudioCLILib), which Talkey does not use, so it is not linked into the Talkey app (checked against the release binary). It is listed here because it appears in Package.resolved.
- "Apache-2.0 with Runtime Library Exception" is the Swift project license: Apache-2.0 plus the exception for compiled binaries.
- This file does not reproduce full license texts. The Apache-2.0 and MIT texts must accompany binary redistributions in accordance with their terms. The app bundles them in `Acknowledgements.txt`, opened from Settings > About > Show Licenses. Regenerate it with `python3 scripts/make-acknowledgements.py` after changing package versions.

## Speech models

Talkey does not ship model weights. It downloads them from Hugging Face on first use and runs them on device. The licenses below were read from each model's Hugging Face model card metadata (`huggingface.co/api/models/<id>`) and checked to match the upstream model.

| Model | Repository used by Talkey | Upstream model | License |
|---|---|---|---|
| Parakeet TDT 0.6B v3 | [FluidInference/parakeet-tdt-0.6b-v3-coreml](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml) (Core ML conversion) | [nvidia/parakeet-tdt-0.6b-v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3) | [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) |
| Nemotron Speech Streaming EN 0.6B | [FluidInference/nemotron-speech-streaming-en-0.6b-coreml](https://huggingface.co/FluidInference/nemotron-speech-streaming-en-0.6b-coreml) (Core ML conversion) | [nvidia/nemotron-speech-streaming-en-0.6b](https://huggingface.co/nvidia/nemotron-speech-streaming-en-0.6b) | [NVIDIA Open Model License](https://www.nvidia.com/en-us/agreements/enterprise-software/nvidia-open-model-license/) |
| Qwen3-ASR 0.6B (4-bit MLX) | [aufklarer/Qwen3-ASR-0.6B-MLX-4bit](https://huggingface.co/aufklarer/Qwen3-ASR-0.6B-MLX-4bit) (MLX conversion) | [Qwen/Qwen3-ASR-0.6B](https://huggingface.co/Qwen/Qwen3-ASR-0.6B) | [Apache-2.0](https://www.apache.org/licenses/LICENSE-2.0) |
| Omnilingual ASR CTC 300M (4-bit MLX) | [aufklarer/Omnilingual-ASR-CTC-300M-MLX-4bit](https://huggingface.co/aufklarer/Omnilingual-ASR-CTC-300M-MLX-4bit) (MLX conversion) | [facebookresearch/omnilingual-asr](https://github.com/facebookresearch/omnilingual-asr) (Meta) | [Apache-2.0](https://www.apache.org/licenses/LICENSE-2.0) |

Notes:

- The Parakeet and Nemotron repository IDs come from FluidAudio 0.18.5 (`ModelNames.swift`); Talkey selects the 560 ms Nemotron chunk size. The Qwen3 ID is `Qwen3Engine.defaultModelId` in `Packages/TalkeyKit/Sources/TalkeyCore/Engines/Qwen3Engine.swift`; the Omnilingual ID is `OmnilingualEngine.defaultModelId` (from speech-swift's `OmnilingualMLXConfig.defaultModelId`).
- CC-BY-4.0 requires attribution: Parakeet TDT 0.6B v3 is by NVIDIA, converted to Core ML by the FluidInference organization on Hugging Face. Changes were made (format conversion).
- The NVIDIA Open Model License has its own conditions on use and redistribution. Talkey does not redistribute the model: the app downloads it from Hugging Face onto the user's Mac, and its use is governed by that license.
- The converted repositories' cards match the upstream licenses. If an upstream license changes, update this file.
