# Talkey

![Talkey: hold a key, talk, let go. The recording overlay showing your words as you speak.](docs/screenshots/hero.png)

[![CI](https://github.com/miteshsawant/talkey/actions/workflows/ci.yml/badge.svg)](https://github.com/miteshsawant/talkey/actions/workflows/ci.yml)

Hold a key, talk, release, and clean text appears at the cursor in any Mac app. Fully on-device, using open speech models. Website: [talkey.cc](https://talkey.cc).

> **Beta: 0.1.0-beta.1.** Talkey is in beta. Expect rough edges, and please [report issues](https://github.com/miteshsawant/talkey/issues). See [CHANGELOG.md](CHANGELOG.md).

## How it works

![Hold the dictation key, talk, let go, and the text is typed at your cursor.](docs/screenshots/how-it-works.png)

## The overlay

![The recording overlay in each state: live words, listening, transcribing, polishing and inserted.](docs/screenshots/overlay.png)

## Menu bar

![The menu bar popup with recent dictations and quick settings for model, microphone, AI cleanup and pause.](docs/screenshots/menu-bar.png)

## Settings

![The Settings window, General pane: dictation key, behavior, double-tap to lock, cancel key and audio options.](docs/screenshots/settings.png)

## Features

- Push-to-talk dictation from the menu bar. Hold Right Option (or your own key), talk, release, and the text is pasted into the front app. Toggle mode and double-tap to lock.
- Three on-device speech models, chosen in Settings: Parakeet TDT v3 (default), Nemotron Streaming with live text, and Qwen3-ASR for more languages. Models download from Hugging Face on first use, and audio never leaves your Mac.
- Recording overlay with a live waveform, Liquid Glass styling, and Reduce Transparency and Reduce Motion support.
- Text cleanup: custom words, replacements, filler removal and spoken commands such as "scratch that".
- Optional cleanup with Apple Intelligence, using editable prompts and its own hotkey.
- History with playback, retry and auto-delete, plus voice activity detection.
- Settings window with search: General, Models, Vocabulary, Post Process, History, Advanced and About.

## Download

Get the latest DMG from [GitHub Releases](https://github.com/miteshsawant/talkey/releases). Open it and drag Talkey onto Applications.

### Opening an unnotarized beta

Beta DMGs are not notarized by Apple, so the first time you open Talkey macOS says it can't verify the app. To allow it:

1. Drag Talkey to Applications and open it once. macOS blocks it.
2. Go to System Settings > Privacy & Security, scroll down, and click **Open Anyway** next to Talkey.

Or run `xattr -dr com.apple.quarantine /Applications/Talkey.app` once. Talkey then asks for Microphone and Accessibility access, which it needs to hear you and paste text.

## Requirements

- macOS 26 or later, on a Mac with Apple Silicon (the app is built for arm64 only)
- To build from source: Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## Engines

| Engine | Package | Mode | Languages |
|---|---|---|---|
| Parakeet TDT v3 (default) | FluidAudio 0.18.5 | Batch | 25 European |
| Nemotron Streaming EN 0.6B | FluidAudio 0.18.5 | Streaming, live text | English |
| Qwen3-ASR 0.6B (4-bit MLX) | speech-swift 0.0.30 | Batch | 30 + Chinese dialects |

Model and package licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Build from source

```sh
git clone https://github.com/miteshsawant/talkey.git
cd talkey/App
xcodegen
open Talkey.xcodeproj
```

Or from the command line, unsigned:

```sh
cd App
xcodegen
xcodebuild -project Talkey.xcodeproj -scheme Talkey -configuration Debug \
  -destination 'platform=macOS,arch=arm64' CODE_SIGNING_ALLOWED=NO build
```

Run the package tests with `cd Packages/TalkeyKit && swift test`. See [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

### Signing (keeps permissions across rebuilds)

By default the app is ad-hoc signed, so it builds without an Apple account. macOS ties Accessibility and Microphone grants to the code signature, and an ad-hoc signature changes on every build, so the grants stop working after a rebuild even though System Settings still shows Talkey switched on.

To avoid that, sign with your own team (a free Personal Team works):

```sh
cd App
cp Config/Local.xcconfig.example Config/Local.xcconfig   # then set DEVELOPMENT_TEAM to your Team ID
xcodegen
xcodebuild -project Talkey.xcodeproj -scheme Talkey -configuration Release \
  -destination 'platform=macOS,arch=arm64' -allowProvisioningUpdates build
```

`App/Config/Local.xcconfig` is gitignored. Your Team ID is the OU field of your certificate: `security find-certificate -c "Apple Development" -p | openssl x509 -noout -subject`.

Run the app from a fixed location, such as `~/Applications/Talkey.app`. If a grant is stuck from an older build, run `tccutil reset Accessibility com.miteshsawant.talkey` and grant it again.

## Layout

```
App/                    Menu bar app (XcodeGen project.yml + SwiftUI sources)
Packages/TalkeyKit/     Swift package
  TalkeyCore            Engines behind one TranscriptionEngine protocol, audio capture, WER
  talkey-spike          CLI to compare engines and candidate models on files and the live mic
docs/                   Notes, including the engine spike guide
scripts/                DMG packaging, license acknowledgements, FLEURS test clips for the spike
site/                   talkey.cc landing page (static, not part of the app build)
design/                 App icon source files
```

To compare engines on your own voice, or candidate models for Indian languages, see [docs/engine-spike.md](docs/engine-spike.md).

## Versioning

Talkey stays on 0.x while it's in beta. The app version lives in `App/project.yml` (`MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`), and `TalkeyReleaseChannel: beta` shows the beta label in the menu and About pane. Remove that key for the first stable release.

Releases are tagged `v<version>-beta.<n>`, for example `v0.1.0-beta.1`. Bump `CURRENT_PROJECT_VERSION` for every build you hand out.

## Make a DMG

```sh
scripts/make-dmg.sh
```

This builds a signed Release app and writes `build/Talkey-<version>-beta.<build>.dmg`. Opening the DMG shows the usual window where you drag Talkey onto Applications. `--skip-build` packages the last build again. The window layout is in `scripts/dmg/settings.py`, and the background comes from `scripts/dmg/make-background.py`.

### Notarizing

With a paid Developer ID, set `DEVELOPMENT_TEAM` to that team, create a notary profile with `xcrun notarytool store-credentials talkey-notary`, and run `NOTARY_PROFILE=talkey-notary scripts/make-dmg.sh`. The script then notarizes and staples the DMG.

## Contributing

Bug reports, ideas and pull requests are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md), and look for issues labelled `good first issue`. Everyone taking part follows the [Code of Conduct](CODE_OF_CONDUCT.md). To report a security problem privately, see [SECURITY.md](SECURITY.md).

## License

Talkey is released under the [MIT License](LICENSE). Third-party packages and models keep their own licenses; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Contact

Questions or feedback: apps@miteshsawant.com. For bugs and feature requests, please [open an issue](https://github.com/miteshsawant/talkey/issues/new/choose).
