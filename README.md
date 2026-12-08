# Talkey

Hold a key, talk, release, and clean text appears at the cursor in any Mac app. Fully on-device, using open speech models.

**Beta: 0.1.0-beta.1.** Talkey is in beta. Hold Right Option, talk, release, and the text is pasted into the front app. Expect rough edges, and please [report issues](https://github.com/miteshsawant/talkey/issues). See [CHANGELOG.md](CHANGELOG.md).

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

## Versioning

Talkey stays on 0.x while it's in beta. The app version lives in `App/project.yml` (`MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`), and `TalkeyReleaseChannel: beta` shows the beta label in the menu and About pane. Remove that key for the first stable release.

Releases are tagged `v<version>-beta.<n>`, for example `v0.1.0-beta.1`. Bump `CURRENT_PROJECT_VERSION` for every build you hand out.

## Make a DMG

```sh
scripts/make-dmg.sh
```

This builds a signed Release app and writes `build/Talkey-<version>-beta.<build>.dmg`. Opening the DMG shows the usual window where you drag Talkey onto Applications. `--skip-build` packages the last build again. The window layout is in `scripts/dmg/settings.py`, and the background comes from `scripts/dmg/make-background.py`.

### Installing a beta DMG

Beta DMGs are signed with a free Apple Development certificate, not a Developer ID, so Apple hasn't notarized them. The first time you open Talkey from one, macOS blocks it. To allow it:

1. Drag Talkey to Applications and open it once. macOS says it can't verify the app.
2. Go to System Settings › Privacy & Security, scroll down, and click **Open Anyway** next to Talkey.

Or run `xattr -dr com.apple.quarantine /Applications/Talkey.app` once.

With a paid Developer ID, set `DEVELOPMENT_TEAM` to that team, create a notary profile with `xcrun notarytool store-credentials talkey-notary`, and run `NOTARY_PROFILE=talkey-notary scripts/make-dmg.sh`. The script then notarizes and staples the DMG.

