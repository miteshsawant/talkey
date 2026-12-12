# Third-party notices

Talkey is released under the [MIT License](LICENSE). It depends on the open source packages and downloads the speech models listed below. Each keeps its own license and copyright. This file lists them for attribution; it is not a substitute for the license texts in each project.

## Swift packages

These are the 41 packages pinned in `Packages/TalkeyKit/Package.resolved`, including transitive ones. Licenses were checked against the `LICENSE` file of each repository at the pinned revision (SwiftPM checkout of the URL shown), not from memory.

Direct dependencies of TalkeyKit: FluidAudio, speech-swift, mlx-swift, swift-argument-parser (only for the `talkey-spike` command line tool). Everything else is pulled in transitively. Not every package is necessarily linked into the app binary; SwiftPM resolves the full graph.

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

Talkey does not ship model weights. The app downloads them from Hugging Face on first use, straight from the repositories below onto the user's Mac, and runs them on device. Licenses were checked on each model's own Hugging Face page and, for NVIDIA's license, on the agreement itself, on 10 and 11 December 2026.

| Model | Used for | Repository used by Talkey | Upstream model | License |
|---|---|---|---|---|
| Parakeet TDT 0.6B v3 | Default engine | [FluidInference/parakeet-tdt-0.6b-v3-coreml](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml) (Core ML conversion) | [nvidia/parakeet-tdt-0.6b-v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3) | [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) |
| Nemotron Speech Streaming EN 0.6B | Live-text engine | [FluidInference/nemotron-speech-streaming-en-0.6b-coreml](https://huggingface.co/FluidInference/nemotron-speech-streaming-en-0.6b-coreml) (Core ML conversion, 560 ms chunks) | [nvidia/nemotron-speech-streaming-en-0.6b](https://huggingface.co/nvidia/nemotron-speech-streaming-en-0.6b) | [NVIDIA Open Model License](https://www.nvidia.com/en-us/agreements/enterprise-software/nvidia-open-model-license/) (version of 24 October 2025) |
| Qwen3-ASR 0.6B (4-bit MLX) | Multilingual engine | [aufklarer/Qwen3-ASR-0.6B-MLX-4bit](https://huggingface.co/aufklarer/Qwen3-ASR-0.6B-MLX-4bit) (MLX 4-bit conversion) | [Qwen/Qwen3-ASR-0.6B](https://huggingface.co/Qwen/Qwen3-ASR-0.6B) | [Apache-2.0](https://www.apache.org/licenses/LICENSE-2.0) |
| Omnilingual ASR CTC 300M (4-bit MLX) | Indian-language engine | [aufklarer/Omnilingual-ASR-CTC-300M-MLX-4bit](https://huggingface.co/aufklarer/Omnilingual-ASR-CTC-300M-MLX-4bit) (MLX 4-bit conversion) | [facebook/omniASR-CTC-300M](https://huggingface.co/facebook/omniASR-CTC-300M) | [Apache-2.0](https://www.apache.org/licenses/LICENSE-2.0) |
| Silero VAD | Trimming silence (Settings > Models, voice activity detection) | [FluidInference/silero-vad-coreml](https://huggingface.co/FluidInference/silero-vad-coreml) (Core ML conversion) | [snakers4/silero-vad](https://github.com/snakers4/silero-vad) | MIT |

### Attribution

- **Parakeet TDT 0.6B v3** by NVIDIA, licensed under [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/). Original model: [nvidia/parakeet-tdt-0.6b-v3](https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3). Modified: converted to Core ML by FluidInference ([FluidInference/parakeet-tdt-0.6b-v3-coreml](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml)). Provided as is, without warranties, as stated in section 5 of the license.
- **Nemotron Speech Streaming EN 0.6B**: Licensed by NVIDIA Corporation under the NVIDIA Open Model License. Converted to Core ML by FluidInference ([FluidInference/nemotron-speech-streaming-en-0.6b-coreml](https://huggingface.co/FluidInference/nemotron-speech-streaming-en-0.6b-coreml)).
- **Qwen3-ASR 0.6B** by the Qwen team, Alibaba Cloud, licensed under Apache-2.0. 4-bit MLX conversion by aufklarer ([aufklarer/Qwen3-ASR-0.6B-MLX-4bit](https://huggingface.co/aufklarer/Qwen3-ASR-0.6B-MLX-4bit)).
- **Omnilingual ASR CTC 300M** by Meta, licensed under Apache-2.0. Original model: [facebook/omniASR-CTC-300M](https://huggingface.co/facebook/omniASR-CTC-300M). 4-bit MLX conversion by aufklarer ([aufklarer/Omnilingual-ASR-CTC-300M-MLX-4bit](https://huggingface.co/aufklarer/Omnilingual-ASR-CTC-300M-MLX-4bit)).
- **Silero VAD** by the Silero Team, licensed under MIT. Converted to Core ML by FluidInference ([FluidInference/silero-vad-coreml](https://huggingface.co/FluidInference/silero-vad-coreml)).

### Notes

- Where the IDs come from: Parakeet, Nemotron and Silero VAD repository IDs are in FluidAudio 0.18.5 (`Sources/FluidAudio/ModelNames.swift`; Silero VAD is loaded by `VadManager`, which Talkey calls from `VoiceActivity.swift`). Talkey selects the 560 ms Nemotron chunk size. The Qwen3 ID is `Qwen3Engine.defaultModelId` in `Packages/TalkeyKit/Sources/TalkeyCore/Engines/Qwen3Engine.swift`; the Omnilingual ID is `OmnilingualEngine.defaultModelId` in `OmnilingualEngine.swift` (from speech-swift's `OmnilingualMLXConfig.defaultModelId`).
- Redistribution: CC-BY-4.0, the NVIDIA Open Model License (section 3.1) and MIT attach their notice requirements to sharing or distributing the model. Talkey's source and DMG contain no weights, so those requirements are not triggered today; the credits above are given anyway. If a future build bundles any model in the app or DMG, it must also ship a copy of that model's license, and for Nemotron a "Notice" text file containing: `Licensed by NVIDIA Corporation under the NVIDIA Open Model License`.
- NVIDIA Open Model License conditions that still apply to anyone who runs the Nemotron model: rights end automatically if a user bypasses or weakens the model's built-in safety guardrails without a substitute, or brings patent or copyright litigation over the model. Talkey runs the converted model as published and does not alter it.
- The Core ML conversion cards disagree with themselves: the FluidInference Parakeet and Nemotron pages carry the upstream license in their metadata (cc-by-4.0 and nvidia-open-model-license), but their written License sections say "Apache 2.0". A conversion cannot relicense the weights, so this file goes by the upstream NVIDIA licenses.
- The `talkey-spike` command line tool (developer only, not part of the app) can also download the 1B and 8-bit Omnilingual variants for comparisons (`talkey-spike compare`, through speech-swift's `OmnilingualMLXConfig`). Their licenses are not checked here; if one becomes an app engine, check it and add it to the table above and to `scripts/make-acknowledgements.py`.
- If an upstream license changes, update this file and the model credits in `scripts/make-acknowledgements.py`, then regenerate `Acknowledgements.txt`.
