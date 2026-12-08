# Talkey

Hold a key, talk, release, and clean text appears at the cursor in any Mac app. Fully on-device, using open speech models.

Status: milestone 2 (core loop). Hold Right Option, talk, release, and the text is pasted into the front app.

## Requirements

- macOS 26 or later, Apple Silicon
- Xcode 26 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) for the app project: `brew install xcodegen`

## Layout

```
App/                    Menu bar app (XcodeGen project.yml + SwiftUI sources)
Packages/TalkeyKit/     Swift package
  TalkeyCore            Engines behind one TranscriptionEngine protocol, audio capture, WER
  talkey-spike          CLI to compare engines on files and the live mic
docs/                   Notes, including the engine spike guide
```

## Engines

| Engine | Package | Mode | Languages |
|---|---|---|---|
| Parakeet TDT v3 (default) | FluidAudio 0.18.5 | Batch | 25 European |
| Nemotron Streaming EN 0.6B | FluidAudio 0.18.5 | Streaming, live text | English |
| Qwen3-ASR 0.6B (4-bit MLX) | speech-swift 0.0.30 | Batch | 30 + Chinese dialects |

Models download from Hugging Face on first use.

## Run the engine spike

See [docs/engine-spike.md](docs/engine-spike.md).

## Build the app

```sh
cd App
xcodegen
open Talkey.xcodeproj
```
